# CLAUDE.md - 引継ぎ情報

このファイルはClaude Codeがプロジェクトを理解するための引継ぎドキュメントです。

---

## クライアント情報

- **担当者**: 田口俊介（SUNLINE株式会社）
- **業種**: 解体業者向けシステム開発
- **エンドユーザー**: 解体業の管理者（社長）

---

## プロジェクトの背景

社長が毎日手書きのノートに翌日の現場配置を書き、スマホで写真を撮ってLINEグループに送っていた。これをデジタル化するためのアプリ。

v3まではlocalStorageのみでデータを保存していたが、「PC再起動でスタッフ登録が消えた」という事故が発生したため、v4でSupabase（PostgreSQL）に移行し、クライアントに提供する本番ツールとして永続化・複数端末同期に対応した。

---

## 現在のバージョン: v4.3（index.html）

### アーキテクチャ

- 単一HTMLファイル構成は維持（CLAUDE.mdの制約通り）
- **外部ライブラリ・SDKは使わず、fetch()でSupabaseのPostgREST APIを直接呼び出す**（Supabase JS SDKすら使わない）
- マスタデータ（ゼネコン・現場・スタッフ・道具・車両・マーク）はSupabaseの各テーブルにid単位でCRUD
- 日別の配置データ（前日プラン／当日確定版）は `placement_records` テーブルにJSONBスナップショットとして保存

### Supabaseプロジェクト

- Project URL: `https://rfxlwdqzccgerorhlmvg.supabase.co`
- anon keyはindex.html冒頭の`SUPABASE_URL`/`SUPABASE_ANON_KEY`定数に埋め込み済み
- テーブル定義は [supabase_schema.sql](supabase_schema.sql) を参照（Supabase SQL Editorで実行済み）
- RLSは有効化した上で、ログイン機能のない社内ツールのためanonキーでの読み書き（delete含む）を許可するポリシーを設定

### データ構造

```javascript
// state: 選択中の作業日の配置データ（Supabaseのplacement_records.plan_payloadと同期）
state = {
  workDate: '',
  holidayStaff: [],
  sites: [{
    id: '',             // カード内の一時ID（'site_1'など）
    genconId: '',       // gencon_master.id
    gencon: '',         // ゼネコン名（選択時にスナップショットとしてコピー）
    siteId: '',         // site_master.id
    siteName: '',       // 現場名（スナップショット）
    workType: '',        // '常用' | '請負'（スナップショット）
    mark: '',
    staff: [{ name:'', tools:[{name:'',qty:1}], attend:true }],   // attendは当日確定版の出勤/欠勤フラグ
    freeStaff: [{ name:'', attend:true }],
    outsourcing: [{ companyId:'', company:'', count:1, tools:[{name:'',qty:1}], vehicles:[] }], // 旧「名前なし人員」を置換。companyIdはoutsource_company_master参照
    vehicle: [],
    notes: '',
    _collapsed: false  // 現場カードの折りたたみ状態（当日保存はされるが表示制御用の一時フラグ）
  }]
}

// masters: マスタデータ（Supabaseの各テーブルから読み込み）
masters = {
  staff: [{id,name,role}],           // 社員|外注|職長|監督
  gencon: [{id,name,kana}],          // ゼネコン・元請け（読み仮名を保持）
  site: [{id,genconId,name,kana,workType}], // ゼネコンに紐づく現場
  mark: [{id,name}],
  tool: [{id,name}],
  vehicle: [{id,name}],
  outsourceCompany: [{id,name,kana}] // 外注会社マスタ（読み仮名を保持、配置入力ではチップ選択）
}
```

### Supabaseテーブル

| テーブル | 役割 |
|---------|------|
| `gencon_master` | ゼネコン・元請けマスタ（name, kana） |
| `site_master` | 現場マスタ（gencon_idで紐づけ、work_type='常用'/'請負'） |
| `staff_master` | スタッフマスタ（社員・外注・職長・監督） |
| `mark_master` | 現場マーク選択肢 |
| `tool_master` | 道具マスタ |
| `vehicle_master` | 車両マスタ |
| `outsource_company_master` | 外注会社マスタ（name, kana） |
| `placement_records` | 日別配置（plan_payload=前日プラン, final_payload=当日確定版, work_date一意） |
| `placement_change_log` | 当日確定版で発生した変更の監査ログ |

### 主要関数（DB連携層）

| 関数名 | 役割 |
|--------|------|
| `dbSelect/dbInsert/dbUpdate/dbUpsert/dbDelete` | PostgREST APIラッパー |
| `queueSaveState()` / `persistPlanPayload()` | state変更を500msデバウンスしてplacement_records.plan_payloadへupsert |
| `toHiragana/sortByKana/filterByQuery` | かな正規化・50音順ソート・検索フィルタ |
| `changeWorkDate(dateStr)` | 作業日変更時に該当日のplan_payloadを読み込み。配置入力(#workDate)・確認送信(#confirmWorkDate)どちらの日付欄からも呼ばれ、双方の値を同期 |
| `migrateLocalToSupabaseIfNeeded()` | 初回起動時、localStorageの旧データをSupabaseへ一度だけ移行 |

### 主要関数（機能別）

| 関数名 | 役割 |
|--------|------|
| `renderGenconChips/renderSiteNameChips` | ゼネコン→現場の連動ピッカー（検索＋50音順＋常/請バッジ） |
| `renderOutsourcing` | 外注（会社名＋人数＋道具/車両）セクション描画 |
| `renderAdminGencon` | 管理タブのゼネコン配下ネスト現場管理 |
| `showFinalPage/renderFinalAccordion` | 当日確定版：日付指定→ゼネコン/現場アコーディオン |
| `buildFinalDiffMessage/saveFinalVersion/logFinalChanges` | 当日確定版の差分メッセージ生成・保存・変更履歴記録 |
| `buildMessage` | 前日配置のLINEメッセージ生成 |

### 重要な仕様・ルール

- **ゼネコン⇄現場の紐づけ**: 現場は必ずいずれかのゼネコンに属する（`site_master.gencon_id`）。配置入力ではゼネコンを選ぶと、そのゼネコンの現場のみが選択肢に出る
- **常用／請負**: 現場ごとに指定。表示は「常」＝赤バッジ、「請」＝青バッジ
- **かな検索・50音順**: ゼネコン・現場は管理画面で読み仮名（ひらがな）を必須登録。検索欄はひらがな・カタカナ・漢字の部分一致に対応
- **外注**: 会社名＋人数のみ（個人名は入力しない）。管理画面で事前登録した外注会社をチップ選択（検索・50音順対応）、その場での新規登録も可能。管理画面で登録済みの道具・車両を配置時に選択可能
- **現場カードの折りたたみ**: ヘッダーバー（青帯）タップで個別に折りたたみ／展開。折りたたみ時は`buildSiteSummaryText()`が全体人数・スタッフ頭文字（道具頭文字付き）・外注会社名＋人数（道具頭文字）・車両頭文字を生成し表示（帯は2行まで折り返し可）。2件以上で「全て折りたたむ/開く」ボタンを表示
- **管理タブのゼネコン折りたたみ**: `genconAdminCollapsed`（セッション限定のSet、DB非永続）でゼネコンブロックごとの開閉を管理。`toggleGenconAdminCollapse(id)`で切替
- **当日確定版**: 前日のplan_payloadをオリジナルとして保持し、当日は自社/臨時スタッフの出勤・欠勤トグル、外注人数のプルダウン変更のみ可能（行の追加・削除は不可、差分計算のため配列の並びを固定）。保存するとfinal_payloadを更新し、変更のみ`placement_change_log`に追記
- **スタッフの排他制御**: あるスタッフが現場Aで選択されたら、現場Bでは薄く表示・選択不可（現場名の排他制御も同様、site_masterのidで判定）
- **休みスタッフ**: トップでチェックすると、全現場のスタッフチップが薄く表示・選択不可
- **役職はLINEメッセージに含めない**（社員・外注・職長・監督はアプリ内識別用のみ）
- **会社ロゴ**: base64でHTMLに埋め込み済み（ヘッダー左上）
- **カラー**: 青基調（--orange: #1A56A0 / --dark: #0D2B5E）、常用=赤、請負=青

### LINEメッセージフォーマット例（前日配置）

```
━━━━━━━━━━━━━━━━
🏗 翌日の現場配置　ご確認ください
━━━━━━━━━━━━━━━━
📅 2026年7月28日（火）
🏖 休み：田中

【現場1】新宿ビル現場（大林組） ◎常
──────────────
👷 田中太郎
　A社 3名（コンプレッサー）（4tダンプ）
🚜 軽車両
📝 注意事項

━━━━━━━━━━━━━━━━
✅ 確認できた方は
「確認しました」と返信ください！
```

### LINEメッセージフォーマット例（当日確定版）

```
━━━━━━━━━━━━━━━━
🔁 当日確定版　変更のご連絡
━━━━━━━━━━━━━━━━
📅 2026年7月28日（火）

■大林組／新宿ビル現場 ◎常
・田中太郎：欠勤
・A社：3→2名（-1）
```

---

## 今後の実装予定

### 優先度中
- UIの改善（先方フィードバック後に対応）
- 現場マーク（〇）の用途が未確定 → 先方に確認後に名称・仕様を決定
- ゼネコン・現場の読み仮名編集は現状`prompt()`ベースの簡易UI（頻度の低い管理操作のため）

---

## 開発・デプロイ

```
修正したindex.htmlをGitHubにアップロード
        ↓
Netlifyが自動検知・30秒で反映
```

- GitHub repo: taguchi-gai/genba-haiichi-app
- Netlify: genba-haichi.netlify.app
- Supabase Project: taguchi-gai's Org / Kurayakougyou-field deployment（rfxlwdqzccgerorhlmvg）

---

## 注意事項

- HTMLファイル1枚構成を維持すること（複数ファイル化しない）
- jQueryなど外部ライブラリは使用しない（Supabase JS SDKも使わず、fetch()でREST APIを直接叩く）
- スマホ・タブレットでの操作性を最優先
- ITリテラシーの低いユーザーが使うため、操作を極力シンプルに保つ
- Supabaseのテーブル変更が必要な場合は [supabase_schema.sql](supabase_schema.sql) にも追記し、Supabase側にも反映すること
