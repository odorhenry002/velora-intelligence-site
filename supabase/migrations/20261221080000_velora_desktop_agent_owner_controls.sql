create table if not exists public.velora_desktop_agent_status (
  user_id uuid primary key references auth.users(id) on delete cascade,
  worker_id text not null check (length(worker_id) between 8 and 120),
  agent_version text not null default '0.1.0',
  state text not null default 'offline' check (state in ('online','paused','offline','error')),
  pause_requested boolean not null default false,
  last_seen_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.velora_desktop_agent_status enable row level security;
revoke all on public.velora_desktop_agent_status from public, anon;
grant select, insert, update on public.velora_desktop_agent_status to authenticated;
drop policy if exists velora_desktop_agent_status_select_self on public.velora_desktop_agent_status;
create policy velora_desktop_agent_status_select_self on public.velora_desktop_agent_status
  for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists velora_desktop_agent_status_insert_self on public.velora_desktop_agent_status;
create policy velora_desktop_agent_status_insert_self on public.velora_desktop_agent_status
  for insert to authenticated with check ((select auth.uid()) = user_id);
drop policy if exists velora_desktop_agent_status_update_self on public.velora_desktop_agent_status;
create policy velora_desktop_agent_status_update_self on public.velora_desktop_agent_status
  for update to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
