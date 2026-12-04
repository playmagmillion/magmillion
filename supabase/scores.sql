-- Magmillion real scores, for the "Where you landed" chart.
-- Paste this whole file into Supabase: SQL Editor, New query, Run.

create table if not exists public.scores (
  id         bigint generated always as identity primary key,
  day        int  not null,                       -- Eruption number minus 1 (day 0 = Nov 2, 2026)
  score      int  not null check (score between 0 and 700 and score % 5 = 0),
  player     text not null check (length(player) between 8 and 64),   -- random id kept in the player's browser
  created_at timestamptz not null default now(),
  unique (day, player)                            -- one daily score per player
);

alter table public.scores enable row level security;

-- Anyone playing can add a score, but only for today's puzzle (give or take a day for time zones).
drop policy if exists "players add today's score" on public.scores;
create policy "players add today's score" on public.scores
  for insert to anon
  with check (day between (current_date - date '2026-11-02') - 1
                      and (current_date - date '2026-11-02') + 1);

-- There is no select policy, so nobody can read the rows or the player ids.
-- The game only gets a count of players at each score through this function.
create or replace function public.day_scores(d int)
returns table (score int, n bigint)
language sql stable security definer set search_path = public
as $$
  select s.score, count(*) from public.scores s where s.day = d group by s.score order by s.score;
$$;

revoke all on function public.day_scores(int) from public;
grant execute on function public.day_scores(int) to anon;
