-- Velora Cloud Opportunity Desk
-- Run this script once in Supabase SQL Editor for the existing project.
create table if not exists public.opportunities (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null check (length(trim(title)) between 1 and 240),
  category text not null default 'Remote job' check (category in ('Remote job','Freelance project','Tender','Grant','Business lead','Partnership','Other')),
  organisation text,
  country text,
  source_url text,
  deadline date,
  skills text,
  status text not null default 'Saved' check (status in ('Saved','Reviewing','Eligible','Preparing','Applied','Interview / follow-up','Won','Rejected','Closed')),
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint opportunities_source_url_valid check (source_url is null or source_url ~* '^https?://')
);
create index if not exists opportunities_org_created_idx on public.opportunities(organization_id, created_at desc);
create index if not exists opportunities_org_status_idx on public.opportunities(organization_id, status);
alter table public.opportunities enable row level security;
drop policy if exists "opportunities_select_member" on public.opportunities;
create policy "opportunities_select_member" on public.opportunities for select to authenticated
using (private.is_org_member(organization_id));
drop policy if exists "opportunities_insert_member" on public.opportunities;
create policy "opportunities_insert_member" on public.opportunities for insert to authenticated
with check (created_by = (select auth.uid()) and private.is_org_member(organization_id));
drop policy if exists "opportunities_update_member" on public.opportunities;
create policy "opportunities_update_member" on public.opportunities for update to authenticated
using (private.is_org_member(organization_id)) with check (private.is_org_member(organization_id));
drop policy if exists "opportunities_delete_admin" on public.opportunities;
create policy "opportunities_delete_admin" on public.opportunities for delete to authenticated
using (private.is_org_member(organization_id, array['owner','admin']));
grant select, insert, update, delete on public.opportunities to authenticated;
