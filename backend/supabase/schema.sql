-- Velora Intelligence: multi-tenant business workspace
-- Apply in a new Supabase project's SQL Editor.
-- Every customer-owned table is protected by PostgreSQL Row Level Security.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 160),
  owner_id uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now()
);

create table if not exists public.organization_members (
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member')),
  created_at timestamptz not null default now(),
  primary key (organization_id, user_id)
);

create table if not exists public.clients (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null check (length(trim(name)) between 1 and 200),
  email text,
  country text,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  client_id uuid references public.clients(id) on delete set null,
  title text not null check (length(trim(title)) between 1 and 200),
  description text,
  status text not null default 'lead'
    check (status in ('lead','quoted','approved','in_progress','waiting_client','completed','cancelled')),
  currency_code text not null default 'NGN' check (currency_code ~ '^[A-Z]{3}$'),
  contract_amount numeric(14,2) not null default 0 check (contract_amount >= 0),
  due_date date,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.project_tasks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  title text not null check (length(trim(title)) between 1 and 200),
  details text,
  status text not null default 'todo' check (status in ('todo','doing','blocked','done')),
  due_date date,
  assigned_to uuid references auth.users(id) on delete set null,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- This is a payment-status ledger only. It does not collect or move money.
create table if not exists public.project_payment_records (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  amount numeric(14,2) not null check (amount > 0),
  currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  status text not null default 'expected' check (status in ('expected','received','refunded','cancelled')),
  reference_note text,
  received_at timestamptz,
  recorded_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now()
);

create index if not exists org_members_user_idx on public.organization_members(user_id);
create index if not exists clients_org_idx on public.clients(organization_id);
create index if not exists projects_org_idx on public.projects(organization_id);
create index if not exists projects_client_idx on public.projects(client_id);
create index if not exists tasks_project_idx on public.project_tasks(project_id);
create index if not exists payments_project_idx on public.project_payment_records(project_id);

-- New organisation creator is automatically its first owner.
create or replace function public.add_organization_creator()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.organization_members (organization_id, user_id, role)
  values (new.id, new.owner_id, 'owner')
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists organization_creator_membership on public.organizations;
create trigger organization_creator_membership
after insert on public.organizations
for each row execute function public.add_organization_creator();

-- Profile is created when a user signs up.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
after insert on auth.users
for each row execute function public.handle_new_auth_user();

alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.clients enable row level security;
alter table public.projects enable row level security;
alter table public.project_tasks enable row level security;
alter table public.project_payment_records enable row level security;

-- Profiles: each user may see and change only their own profile.
drop policy if exists "profile_select_self" on public.profiles;
create policy "profile_select_self" on public.profiles for select to authenticated using (id = (select auth.uid()));
drop policy if exists "profile_update_self" on public.profiles;
create policy "profile_update_self" on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- SECURITY DEFINER membership helper avoids recursive RLS policy evaluation.
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create or replace function private.is_org_member(p_org_id uuid, p_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.organization_members m
    where m.organization_id = p_org_id
      and m.user_id = (select auth.uid())
      and (p_roles is null or m.role = any(p_roles))
  );
$$;
revoke all on function private.is_org_member(uuid, text[]) from public;
grant execute on function private.is_org_member(uuid, text[]) to authenticated;

-- Organisation: owner and members may read; only owner changes organisation details.
drop policy if exists "org_select_member" on public.organizations;
create policy "org_select_member" on public.organizations for select to authenticated
using (private.is_org_member(id));
drop policy if exists "org_insert_owner" on public.organizations;
create policy "org_insert_owner" on public.organizations for insert to authenticated with check (owner_id = (select auth.uid()));
drop policy if exists "org_update_owner" on public.organizations;
create policy "org_update_owner" on public.organizations for update to authenticated
using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
drop policy if exists "org_delete_owner" on public.organizations;
create policy "org_delete_owner" on public.organizations for delete to authenticated using (owner_id = (select auth.uid()));

-- Membership: users see their own membership; owners/admins manage membership.
drop policy if exists "membership_select_org" on public.organization_members;
create policy "membership_select_org" on public.organization_members for select to authenticated
using (user_id = (select auth.uid()) or private.is_org_member(organization_id, array['owner','admin']));
drop policy if exists "membership_insert_admin" on public.organization_members;
create policy "membership_insert_admin" on public.organization_members for insert to authenticated
with check (private.is_org_member(organization_id, array['owner']) or (role = 'member' and private.is_org_member(organization_id, array['admin'])));
drop policy if exists "membership_delete_admin" on public.organization_members;
create policy "membership_delete_admin" on public.organization_members for delete to authenticated
using (private.is_org_member(organization_id, array['owner']));

-- Organisation-scoped records. Membership is enforced inside the database on every request.
do $$
declare t text;
begin
  foreach t in array array['clients','projects','project_tasks','project_payment_records'] loop
    execute format('drop policy if exists %I on public.%I', t || '_select_member', t);
    execute format('create policy %I on public.%I for select to authenticated using (private.is_org_member(organization_id))', t || '_select_member', t);
    execute format('drop policy if exists %I on public.%I', t || '_update_member', t);
    execute format('create policy %I on public.%I for update to authenticated using (private.is_org_member(organization_id)) with check (private.is_org_member(organization_id))', t || '_update_member', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete_admin', t);
    execute format('create policy %I on public.%I for delete to authenticated using (private.is_org_member(organization_id, array[''owner'',''admin'']))', t || '_delete_admin', t);
  end loop;
end $$;

-- Insert ownership is checked separately because the audit column differs by table.
drop policy if exists "clients_insert_member" on public.clients;
create policy "clients_insert_member" on public.clients for insert to authenticated
with check (created_by = (select auth.uid()) and private.is_org_member(organization_id));
drop policy if exists "projects_insert_member" on public.projects;
create policy "projects_insert_member" on public.projects for insert to authenticated
with check (created_by = (select auth.uid()) and private.is_org_member(organization_id));
drop policy if exists "project_tasks_insert_member" on public.project_tasks;
create policy "project_tasks_insert_member" on public.project_tasks for insert to authenticated
with check (created_by = (select auth.uid()) and private.is_org_member(organization_id));
drop policy if exists "project_payment_records_insert_member" on public.project_payment_records;
create policy "project_payment_records_insert_member" on public.project_payment_records for insert to authenticated
with check (recorded_by = (select auth.uid()) and private.is_org_member(organization_id));

-- Prevent clients from changing ownership/audit columns through ordinary updates.
grant select, insert, update, delete on public.organizations, public.organization_members,
  public.clients, public.projects, public.project_tasks, public.project_payment_records to authenticated;
grant select, update on public.profiles to authenticated;
