-- Approval system for new sign-ups. Run once in Supabase: SQL Editor -> New query -> paste -> Run.
-- Safe to run again.

create table if not exists public.profiles (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  email      text not null default '',
  status     text not null default 'pending' check (status in ('pending','approved','blocked')),
  is_admin   boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

-- Helper checks (security definer so the rules below can use them without looping on themselves).
create or replace function public.is_approved() returns boolean
language sql security definer stable set search_path = '' as $$
  select exists (select 1 from public.profiles where user_id = auth.uid() and status = 'approved')
$$;

create or replace function public.is_admin() returns boolean
language sql security definer stable set search_path = '' as $$
  select exists (select 1 from public.profiles where user_id = auth.uid() and status = 'approved' and is_admin)
$$;

-- Every new sign-up automatically gets a PENDING profile.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (user_id, email) values (new.id, coalesce(new.email, ''))
  on conflict (user_id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Existing accounts (you) are approved, and the oldest account becomes the admin.
insert into public.profiles (user_id, email, status)
  select id, coalesce(email, ''), 'approved' from auth.users
  on conflict (user_id) do nothing;
update public.profiles set is_admin = true, status = 'approved'
  where user_id = (select id from auth.users order by created_at asc limit 1);

-- Who can see and change profiles.
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant update (status) on public.profiles to authenticated;   -- only the status column, and only admins (policy below)

drop policy if exists "profiles read" on public.profiles;
create policy "profiles read" on public.profiles for select to authenticated
  using (user_id = auth.uid() or public.is_admin());

drop policy if exists "profiles admin update" on public.profiles;
create policy "profiles admin update" on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Ledger data: only APPROVED users, and only their own row.
drop policy if exists "own row select" on public.ledger;
drop policy if exists "own row insert" on public.ledger;
drop policy if exists "own row update" on public.ledger;
drop policy if exists "approved select" on public.ledger;
drop policy if exists "approved insert" on public.ledger;
drop policy if exists "approved update" on public.ledger;

create policy "approved select" on public.ledger for select to authenticated
  using (auth.uid() = user_id and public.is_approved());
create policy "approved insert" on public.ledger for insert to authenticated
  with check (auth.uid() = user_id and public.is_approved());
create policy "approved update" on public.ledger for update to authenticated
  using (auth.uid() = user_id and public.is_approved())
  with check (auth.uid() = user_id and public.is_approved());
