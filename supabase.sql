-- Таблица рекордов для «Последнего Огонька».
-- Выполните целиком в Supabase: SQL Editor -> New query -> вставить -> Run.

create table if not exists public.scores (
  id         bigint generated always as identity primary key,
  name       text    not null check (char_length(name) between 2 and 16 and name = btrim(name)),
  seconds    integer not null check (seconds between 0 and 600),
  kills      integer not null check (kills between 0 and 50000),
  level      integer not null check (level between 1 and 300),
  won        boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.scores enable row level security;

-- Игроки (роль anon) могут только читать и добавлять. Менять и удалять чужие записи нельзя.
drop policy if exists "scores read"   on public.scores;
drop policy if exists "scores insert" on public.scores;
create policy "scores read"   on public.scores for select to anon using (true);
create policy "scores insert" on public.scores for insert to anon with check (true);

grant usage on schema public to anon;
grant select, insert on public.scores to anon;

-- Лучший результат каждого имени (имена без учёта регистра).
create or replace view public.leaderboard with (security_invoker = on) as
select distinct on (lower(name)) name, seconds, kills, level, won, created_at
from public.scores
order by lower(name), seconds desc, kills desc;

grant select on public.leaderboard to anon;
