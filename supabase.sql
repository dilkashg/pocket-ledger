-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
create table if not exists public.ledger (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data       jsonb       not null,
  rev        integer     not null default 1,
  updated_at timestamptz not null default now()
);

alter table public.ledger enable row level security;

-- Signed-in users may read, add and update rows (row-level security below limits them to their own row).
-- Anonymous visitors get nothing. Newer Supabase projects do not grant this automatically.
grant select, insert, update on public.ledger to authenticated;

-- Each signed-in user can only see and change their own row.
create policy "own row select" on public.ledger for select to authenticated using (auth.uid() = user_id);
create policy "own row insert" on public.ledger for insert to authenticated with check (auth.uid() = user_id);
create policy "own row update" on public.ledger for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
-- No delete policy on purpose: the app can never delete your cloud copy.
