\\set ON_ERROR_STOP on

-- Isolated callback-to-PostgREST-to-PostgreSQL/Vault integration fixture.
-- This file runs only in a disposable GitHub Actions Supabase Postgres container.
create extension if not exists pgcrypto;
create schema if not exists auth;
create schema if not exists private;
create schema if not exists vault;
create extension if not exists supabase_vault with schema vault;

do $roles$
begin
  if not exists (select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end
$roles$;
alter role service_role bypassrls;
grant usage on schema public to anon, authenticated, service_role;

create or replace function auth.jwt()
returns jsonb language sql stable
as $$ select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;

create table if not exists auth.users (id uuid primary key);
create table if not exists public.organizations (id uuid primary key);

create table private.commerce_oauth_states (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null check (provider='shopify'),
  shop_domain text not null,
  requested_scopes text[] not null default '{}'::text[],
  state_hash text not null unique,
  redirect_uri text not null,
  expires_at timestamptz not null,
  consumed_at timestamptz,
  created_at timestamptz not null default now()
);
create table private.commerce_provider_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  provider text not null,
  display_name text not null,
  external_account_ref text,
  connection_status text not null,
  granted_scopes text[] not null,
  token_secret_id uuid,
  provider_region text,
  last_sync_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_error_code text,
  last_error_at timestamptz,
  constraint commerce_provider_connections_account_unique unique (organization_id,provider,external_account_ref)
);
create sequence private.commerce_integration_audit_id_seq;
create table private.commerce_integration_audit (
  id bigint primary key,
  organization_id uuid not null references public.organizations(id) on delete cascade,
  connection_id uuid references private.commerce_provider_connections(id) on delete set null,
  actor_user_id uuid references auth.users(id) on delete set null,
  event_type text not null,
  outcome text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter sequence private.commerce_integration_audit_id_seq owned by private.commerce_integration_audit.id;
alter table private.commerce_oauth_states enable row level security;
alter table private.commerce_provider_connections enable row level security;
alter table private.commerce_integration_audit enable row level security;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;
revoke all on all tables in schema private from public, anon, authenticated;
grant select,insert,update,delete on private.commerce_oauth_states,private.commerce_provider_connections to service_role;
grant select,insert on private.commerce_integration_audit to service_role;
grant usage,select on sequence private.commerce_integration_audit_id_seq to service_role;

grant usage on schema vault to service_role;
grant select on vault.decrypted_secrets to service_role;
grant execute on function vault.create_secret(text,text,text,uuid) to service_role;
grant execute on function vault.update_secret(uuid,text,text,text,uuid) to service_role;

-- Apply the exact candidate migration; no private-schema API exposure is configured.
\\ir ../migrations/20261224180000_shopify_oauth_finalize.sql

insert into public.organizations(id) values ('22222222-2222-4222-8222-222222222222');
insert into auth.users(id) values ('33333333-3333-4333-8333-333333333333');
insert into private.commerce_oauth_states(
  id,organization_id,user_id,provider,shop_domain,requested_scopes,state_hash,redirect_uri,expires_at
) values (
  '11111111-1111-4111-8111-111111111111',
  '22222222-2222-4222-8222-222222222222',
  '33333333-3333-4333-8333-333333333333',
  'shopify','velora-demo.myshopify.com',
  array['read_products','read_inventory'],
  'e8c5cbb1ac0e7899412400f9977f197fa46df42a77116e5de541708147628d70',
  'https://gecptrxvdjwdtlktmmry.supabase.co/functions/v1/commerce-connection-callback',
  now()+interval '10 minutes'
);
notify pgrst, 'reload schema';
