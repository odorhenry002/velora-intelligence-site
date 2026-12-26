\set ON_ERROR_STOP on
-- Disposable Supabase-Postgres fixture for the permission-boundary migration.
do $roles$
begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin; end if;
end
$roles$;

create schema if not exists auth;
create schema if not exists private;
create or replace function auth.uid()
returns uuid language sql stable
as $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
create or replace function private.is_org_member(p_organization_id uuid)
returns boolean language sql stable
as $$ select p_organization_id is not null $$;
grant usage on schema auth, private to authenticated;
grant execute on function auth.uid() to authenticated;
grant execute on function private.is_org_member(uuid) to authenticated;

create table public.global_funding_applications (
  id uuid primary key,
  user_id uuid not null,
  organization_id uuid not null
);
create table public.global_funding_submission_authorizations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  organization_id uuid not null,
  application_id uuid not null
);
create table public.permission_boundary_probe (id bigint primary key);

alter table public.global_funding_applications enable row level security;
create policy funding_applications_select_own on public.global_funding_applications
  for select to authenticated using (user_id = (select auth.uid()));
alter table public.global_funding_submission_authorizations enable row level security;

-- Reproduce the unsafe existing grants while retaining ordinary RLS CRUD.
grant select, references, trigger, truncate, maintain on all tables in schema public to anon;
grant select, insert, update, delete, references, trigger, truncate, maintain
  on all tables in schema public to authenticated, service_role;
grant references (id) on table public.global_funding_applications to authenticated;
grant usage on schema public to anon, authenticated, service_role;

-- Reproduce unsafe default ACLs for both production object-creation roles.
alter default privileges for role postgres in schema public
  grant references, trigger, truncate, maintain on tables to anon, authenticated, service_role;
alter default privileges for role supabase_admin in schema public
  grant references, trigger, truncate, maintain on tables to anon, authenticated, service_role;

insert into public.global_funding_applications (id,user_id,organization_id) values
('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001'),
('10000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000002');
