# 現場配置アプリ（解体業向け）

## 概要

解体業者の管理者（社長）が翌日の現場人員配置を入力し、LINEグループに送信するためのWebアプリ。

- **対象ユーザー**: 管理者（社長）がスマホ・タブレットで操作
- **受信者**: 現場スタッフ（ITリテラシー低め）
- **送信方法**: LINEメッセージをコピー→貼り付け

## 技術スタック

- HTML / CSS / JavaScript（単一ファイル構成、外部ライブラリなし）
- データ保存: Supabase（PostgreSQL、fetch()でREST APIを直接呼び出し）
- ホスティング: Netlify
- バージョン管理: GitHub

## 公開URL

- GitHub: https://github.com/taguchi-gai/genba-haiichi-app
- Netlify: https://stirring-heliotrope-f346a1.netlify.app（URL変更予定）

## ファイル構成

```
genba-project/
├── index.html          # アプリ本体（全機能が1ファイルに集約）
├── supabase_schema.sql # Supabaseテーブル定義（SQL Editorで実行）
├── README.md           # このファイル
├── CLAUDE.md           # Claude Code向け引継ぎ情報
└── CHANGELOG.md        # 変更履歴
```

## 画面構成

| 画面 | 説明 |
|------|------|
| 配置入力 | 翌日の現場・スタッフ・外注・道具・車両を入力（ゼネコン→現場の連動選択、かな検索対応） |
| 確認・送信 | 全現場を一覧確認、LINEメッセージを生成・コピー。「当日確定版」もここから作成 |
| 管理 | スタッフ・ゼネコン／現場（常用・請負）・現場マーク・道具・車両をマスタ登録 |

## 当日確定版

前日に作成した配置予定に対し、当日発生した欠員や人数変更を反映して差分メッセージを作成する機能。確認・送信ページの「📅 当日確定版を作成する」から日付を指定して開く。

## データベース（Supabase）

- Project: taguchi-gai's Org / Kurayakougyou-field deployment
- テーブル定義: [supabase_schema.sql](supabase_schema.sql)
- 接続情報はindex.html冒頭の`SUPABASE_URL`/`SUPABASE_ANON_KEY`に設定済み

## 今後の予定

- [ ] フィードバックによる UI/UX 改善
- [ ] 現場マーク（〇）の用途確定
