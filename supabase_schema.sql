-- ============================================================
-- 現場配置アプリ v4 - Supabaseスキーマ
-- Supabaseダッシュボード → SQL Editor に貼り付けて実行してください
-- ============================================================

-- ゼネコン・元請けマスタ
create table if not exists gencon_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kana text not null,
  created_at timestamptz default now()
);

-- 現場マスタ（ゼネコンに紐づく／常用・請負を保持）
create table if not exists site_master (
  id uuid primary key default gen_random_uuid(),
  gencon_id uuid not null references gencon_master(id) on delete cascade,
  name text not null,
  kana text not null,
  work_type text not null check (work_type in ('常用','請負')),
  created_at timestamptz default now()
);

-- スタッフマスタ（社員・外注・職長・監督）
create table if not exists staff_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  role text not null check (role in ('社員','外注','職長','監督')),
  created_at timestamptz default now()
);

-- 現場マーク選択肢
create table if not exists mark_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz default now()
);

-- 道具マスタ
create table if not exists tool_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz default now()
);

-- 車両マスタ
create table if not exists vehicle_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz default now()
);

-- 外注会社マスタ
create table if not exists outsource_company_master (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kana text not null,
  created_at timestamptz default now()
);

-- 日別配置データ（前日プラン／当日確定版をJSONBで保持）
create table if not exists placement_records (
  id uuid primary key default gen_random_uuid(),
  work_date date not null unique,
  plan_payload jsonb not null,
  final_payload jsonb,
  final_confirmed_at timestamptz,
  updated_at timestamptz default now()
);

-- 当日確定版の変更履歴（監査用の追記ログ）
create table if not exists placement_change_log (
  id uuid primary key default gen_random_uuid(),
  work_date date not null,
  changed_at timestamptz default now(),
  site_label text not null,
  item_type text not null check (item_type in ('staff','outsourcing')),
  item_label text not null,
  before_value text,
  after_value text
);

-- ============================================================
-- RLS（Row Level Security）
-- ログイン機能のない社内ツールのため、anonキーでの読み書きを許可する。
-- 複数クライアントへの展開時はクライアントごとに別プロジェクトを払い出す想定。
-- ============================================================
alter table gencon_master enable row level security;
alter table site_master enable row level security;
alter table staff_master enable row level security;
alter table mark_master enable row level security;
alter table tool_master enable row level security;
alter table vehicle_master enable row level security;
alter table outsource_company_master enable row level security;
alter table placement_records enable row level security;
alter table placement_change_log enable row level security;

create policy "anon_all_gencon_master" on gencon_master for all using (true) with check (true);
create policy "anon_all_site_master" on site_master for all using (true) with check (true);
create policy "anon_all_staff_master" on staff_master for all using (true) with check (true);
create policy "anon_all_mark_master" on mark_master for all using (true) with check (true);
create policy "anon_all_tool_master" on tool_master for all using (true) with check (true);
create policy "anon_all_vehicle_master" on vehicle_master for all using (true) with check (true);
create policy "anon_all_outsource_company_master" on outsource_company_master for all using (true) with check (true);
create policy "anon_all_placement_records" on placement_records for all using (true) with check (true);
create policy "anon_all_placement_change_log" on placement_change_log for all using (true) with check (true);

-- ============================================================
-- 車両マスタ 初期データ（既存index.htmlのデフォルト値を踏襲）
-- ============================================================
insert into vehicle_master (name) values
  ('4tダンプ'),('2tダンプ'),('10tダンプ'),('ユニック'),
  ('バックホウ（大）'),('バックホウ（小）'),('ミニショベル'),
  ('解体重機（大）'),('解体重機（中）'),('クレーン車'),
  ('高所作業車'),('散水車'),('軽車両'),('コンテナボックス')
on conflict do nothing;

insert into tool_master (name) values
  ('コンプレッサー'),('手元')
on conflict do nothing;
