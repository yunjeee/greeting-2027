-- 존댓말 편지 기능 추가 (이미 schema.sql을 실행한 프로젝트용)
-- Supabase 대시보드 > SQL Editor에 통째로 붙여 넣고 Run을 누르세요. 여러 번 실행해도 괜찮습니다.
-- is_owner(내 이메일)는 건드리지 않아요.

alter table public.letters add column if not exists polite boolean not null default false;

-- 돌려주는 칸이 바뀌어서 함수를 지웠다가 다시 만들어요.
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
