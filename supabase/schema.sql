-- Synced progress: one row per account holding the game in progress and best
-- times as JSON (see lib/sync/progress.dart). Run once in the Supabase SQL
-- editor.

create table if not exists public.progress (
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.progress enable row level security;

grant select, insert, update on table public.progress to authenticated;

-- Each account can only see and change its own row.
create policy "Read own progress"
  on public.progress for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Create own progress"
  on public.progress for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Update own progress"
  on public.progress for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
