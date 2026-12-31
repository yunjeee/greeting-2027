-- 2027 연하장: 친구별 편지와 답장
-- Supabase 대시보드 > SQL Editor에 통째로 붙여 넣고 Run을 누르세요.
-- 실행하기 전에 바로 아래 is_owner 함수 안의 'me@example.com'을 편지함에 로그인할 내 이메일로 바꿔 주세요.
-- (이메일은 이 한 곳에만 적으면 됩니다. 여러 번 실행해도 괜찮습니다.)

create or replace function public.is_owner()
returns boolean
language sql stable
as $$
  select coalesce(auth.jwt() ->> 'email', '') = 'me@example.com'
$$;

-- =========================================================
-- 편지: 친구마다 한 통씩. 코드를 아는 사람만 자기 편지를 열 수 있어요.
-- =========================================================
create table if not exists public.letters (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  code       text not null unique check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  to_name    text not null check (char_length(to_name) between 1 and 20),  -- 편지에 보이는 이름
  memo       text check (char_length(memo) <= 40),                         -- 나만 보는 메모 (동명이인 구분용)
  title      text check (char_length(title) <= 40),
  body       text not null check (char_length(body) between 1 and 2000),
  ps         text check (char_length(ps) <= 200),
  polite     boolean not null default false                               -- 게임 화면을 존댓말로
);
alter table public.letters add column if not exists polite boolean not null default false;

alter table public.letters enable row level security;

-- 편지 목록은 나만 보고 쓰고 고치고 지울 수 있어요.
grant select, insert, update, delete on public.letters to authenticated;

drop policy if exists "owner manages letters" on public.letters;
create policy "owner manages letters"
  on public.letters for all
  to authenticated
  using (public.is_owner())
  with check (public.is_owner());

-- 친구들은 테이블을 직접 못 보고, 코드를 넣었을 때 그 편지 한 통만 받아요.
-- 나만 보는 메모(memo)는 돌려주지 않아요.
drop function if exists public.get_letter(text);
create function public.get_letter(p_code text)
returns table (to_name text, title text, body text, ps text, polite boolean)
language sql stable
security definer
set search_path = public
as $$
  select l.to_name, l.title, l.body, l.ps, l.polite
  from public.letters l
  where l.code = upper(btrim(p_code))
  limit 1
$$;

revoke all on function public.get_letter(text) from public;
grant execute on function public.get_letter(text) to anon, authenticated;

-- =========================================================
-- 답장: 친구들은 쓰기만, 읽기와 지우기는 나만
-- =========================================================
create table if not exists public.replies (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  name        text not null check (char_length(name) between 1 and 20),
  message     text not null check (char_length(message) between 1 and 500),
  stamp       text not null default 'heart' check (stamp in ('heart', 'sheep', 'star', 'smile')),
  fortune     text check (char_length(fortune) <= 20),
  letter_code text check (letter_code ~ '^[A-HJ-NP-Z2-9]{6}$')               -- 어느 편지에 온 답장인지
);

-- 예전 버전의 schema.sql을 이미 실행했다면 이 줄이 코드 칸을 더해 줘요.
alter table public.replies add column if not exists letter_code text check (letter_code ~ '^[A-HJ-NP-Z2-9]{6}$');

alter table public.replies enable row level security;

grant usage on schema public to anon, authenticated;
grant insert (name, message, stamp, fortune, letter_code) on public.replies to anon, authenticated;
grant select, delete on public.replies to authenticated;

drop policy if exists "anyone can leave a reply" on public.replies;
create policy "anyone can leave a reply"
  on public.replies for insert
  to anon, authenticated
  with check (true);

drop policy if exists "only owner can read" on public.replies;
create policy "only owner can read"
  on public.replies for select
  to authenticated
  using (public.is_owner());

drop policy if exists "only owner can delete" on public.replies;
create policy "only owner can delete"
  on public.replies for delete
  to authenticated
  using (public.is_owner());

-- =========================================================
-- 방문 기록: 친구들은 남기기만, 보기는 나만
-- =========================================================

create table if not exists public.visits (
  id          bigint generated always as identity primary key,
  created_at  timestamptz not null default now(),
  kind        text not null check (kind in ('open', 'read')),   -- open: 링크를 열었음, read: 편지 봉투까지 열었음
  letter_code text check (letter_code is null or letter_code ~ '^[A-HJ-NP-Z2-9]{6}$'),  -- 비어 있으면 공통 연하장
  visitor     text check (visitor is null or visitor ~ '^[a-z0-9]{8,32}$')
);

alter table public.visits enable row level security;

grant insert on public.visits to anon, authenticated;
grant select, delete on public.visits to authenticated;

drop policy if exists "anyone can log a visit" on public.visits;
create policy "anyone can log a visit"
  on public.visits for insert
  to anon, authenticated
  with check (true);

drop policy if exists "owner reads visits" on public.visits;
create policy "owner reads visits"
  on public.visits for select
  to authenticated
  using (public.is_owner());

drop policy if exists "owner deletes visits" on public.visits;
create policy "owner deletes visits"
  on public.visits for delete
  to authenticated
  using (public.is_owner());
