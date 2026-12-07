-- Таблица рекордов для «Последнего Огонька» (версия с уровнями, героями и ежедневным забегом).
-- Выполните целиком в Supabase: SQL Editor -> New query -> вставить -> Run.
-- Если вы уже запускали старую версию этого скрипта, сначала выполните:
--   drop table if exists public.scores cascade;
--
-- Миграция на 15 уровней: если таблица уже создана с ограничением «stage between 1 and 5»
-- и вы не хотите терять рекорды, вместо удаления выполните:
--   alter table public.scores drop constraint if exists scores_stage_check;
--   alter table public.scores add constraint scores_stage_check check (stage between 1 and 15);
--   alter table public.scores drop constraint if exists scores_score_check;
--   alter table public.scores add constraint scores_score_check check (score between 0 and 2000000);
-- (имя ограничения можно проверить в Table Editor -> scores -> Constraints.)

create table if not exists public.scores (
  id         bigint generated always as identity primary key,
  name       text    not null check (char_length(name) between 2 and 16 and name = btrim(name)),
  mode       text    not null default 'main' check (mode ~ '^(main|daily-[0-9]{4}-[0-9]{2}-[0-9]{2})$'),
  hero       text    not null default 'ember' check (hero in ('ember','candle','lamp','match')),
  score      integer not null check (score between 0 and 2000000),
  stage      integer not null check (stage between 1 and 15),
  kills      integer not null check (kills between 0 and 100000),
  seconds    integer not null check (seconds between 0 and 36000),
  level      integer not null check (level between 1 and 500),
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

-- Лучший результат каждого имени в режиме (кампания или конкретный день).
drop view if exists public.leaderboard;
create view public.leaderboard with (security_invoker = on) as
select distinct on (mode, lower(name)) name, mode, hero, score, stage, kills, seconds, level, won, created_at
from public.scores
order by mode, lower(name), score desc, created_at;

-- То же, но отдельно для каждого героя.
drop view if exists public.leaderboard_hero;
create view public.leaderboard_hero with (security_invoker = on) as
select distinct on (mode, hero, lower(name)) name, mode, hero, score, stage, kills, seconds, level, won, created_at
from public.scores
order by mode, hero, lower(name), score desc, created_at;

grant select on public.leaderboard, public.leaderboard_hero to anon;
