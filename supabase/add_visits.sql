-- 방문 기록 추가 (이미 schema.sql을 실행한 프로젝트용)
-- Supabase 대시보드 > SQL Editor에 통째로 붙여 넣고 Run을 누르세요. 여러 번 실행해도 괜찮습니다.
-- 누가 열었는지는 모르고, 브라우저마다 만든 무작위 번호와 어떤 편지(코드)를 열었는지만 남아요.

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
