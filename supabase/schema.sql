-- نفّذ هذا الملف كاملاً في Supabase > SQL Editor
create extension if not exists pgcrypto;

create table if not exists media (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('channel','movie','series','show')),
  title text not null,
  image text, url text, category text, country text, description text,
  year int, sort int default 0,
  created_at timestamptz default now()
);
create index if not exists media_kind_idx on media(kind, sort);

create table if not exists episodes (
  id uuid primary key default gen_random_uuid(),
  series_id uuid not null references media(id) on delete cascade,
  season int default 1, episode int default 1,
  title text, url text not null,
  created_at timestamptz default now()
);

create table if not exists matches (
  id uuid primary key default gen_random_uuid(),
  home text not null, away text not null,
  home_logo text, away_logo text, tournament text,
  kickoff timestamptz not null,
  status text not null default 'upcoming' check (status in ('upcoming','live','finished')),
  home_score int, away_score int, url text,
  created_at timestamptz default now()
);
create index if not exists matches_kickoff_idx on matches(kickoff);

create table if not exists admins (email text primary key);

alter table media enable row level security;
alter table episodes enable row level security;
alter table matches enable row level security;
alter table admins enable row level security;

create policy "admins see self" on admins for select to authenticated
  using (email = auth.jwt()->>'email');

create policy "read media" on media for select using (true);
create policy "read episodes" on episodes for select using (true);
create policy "read matches" on matches for select using (true);

create policy "admin write media" on media for all to authenticated
  using (exists (select 1 from admins a where a.email = auth.jwt()->>'email'))
  with check (exists (select 1 from admins a where a.email = auth.jwt()->>'email'));
create policy "admin write episodes" on episodes for all to authenticated
  using (exists (select 1 from admins a where a.email = auth.jwt()->>'email'))
  with check (exists (select 1 from admins a where a.email = auth.jwt()->>'email'));
create policy "admin write matches" on matches for all to authenticated
  using (exists (select 1 from admins a where a.email = auth.jwt()->>'email'))
  with check (exists (select 1 from admins a where a.email = auth.jwt()->>'email'));

-- بعد إنشاء حسابك في Authentication > Users أضف بريدك كمدير:
-- insert into admins(email) values ('you@example.com');
-- ثم عطّل التسجيل العام: Authentication > Providers > Email > Allow new users to sign up = OFF
