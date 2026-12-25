\set ON_ERROR_STOP on
-- Disposable PostgreSQL 17 harness. This is not a production migration.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;
create schema auth;
create function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;

create table public.organizations (
  id uuid primary key,
  owner_id uuid not null
);
create table public.global_sales_prospects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  email text,
  contact_basis text not null default 'unknown',
  verification_status text not null default 'unverified',
  lead_status text not null default 'new',
  source_url text
);
create table public.velora_action_requests (id uuid primary key default gen_random_uuid());
grant select, update on public.global_sales_prospects to authenticated;

\i supabase/migrations/20261224235000_velora_email_suppressions.sql

insert into public.organizations(id, owner_id)
values ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');

insert into public.global_sales_prospects(
  id, organization_id, email, contact_basis, verification_status, lead_status, source_url
) values (
  '22222222-2222-4222-8222-222222222222',
  '11111111-1111-4111-8111-111111111111',
  'person@example.com','public_business_contact','unverified','new','https://example.com/contact'
);

-- Non-owner cannot mark a prospect verified.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
do $$
begin
  begin
    update public.global_sales_prospects
      set verification_status='verified'
      where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: non-owner verification unexpectedly succeeded';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Only the workspace owner%' then raise; end if;
  end;
end $$;
reset role;

-- Workspace owner can verify and approve only with all required evidence.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
update public.global_sales_prospects
  set verification_status='verified'
  where id='22222222-2222-4222-8222-222222222222';
update public.global_sales_prospects
  set lead_status='approved_to_contact'
  where id='22222222-2222-4222-8222-222222222222';
reset role;

-- A non-owner cannot silently replace the email or evidence on an approved prospect.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
do $$
begin
  begin
    update public.global_sales_prospects
      set email='attacker@example.net'
      where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: non-owner contact email edit unexpectedly succeeded';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Only the workspace owner%' then raise; end if;
  end;
end $$;
reset role;

-- Workspace owner can set Do Not Contact, but nobody can reverse it.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
update public.global_sales_prospects
  set lead_status='do_not_contact'
  where id='22222222-2222-4222-8222-222222222222';
do $$
begin
  begin
    update public.global_sales_prospects
      set lead_status='approved_to_contact'
      where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: Do Not Contact reversal unexpectedly succeeded';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Do Not Contact is locked%' then raise; end if;
  end;
end $$;
reset role;

-- Client roles have no direct table access; service role can record an idempotent suppression.
do $$
begin
  if has_table_privilege('anon','public.velora_email_suppressions','select') then
    raise exception 'FAIL: anon can read suppression register';
  end if;
  if has_table_privilege('authenticated','public.velora_email_delivery_review','select') then
    raise exception 'FAIL: authenticated can read delivery review queue';
  end if;
  if not has_table_privilege('service_role','public.velora_email_suppressions','insert') then
    raise exception 'FAIL: service_role cannot insert suppressions';
  end if;
end $$;

set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
select public.velora_record_email_suppression(
  '11111111-1111-4111-8111-111111111111','Person@Example.com','hard_bounce',
  'test_harness','message-1','thread-1','{"test":true}'::jsonb
);
select public.velora_record_email_suppression(
  '11111111-1111-4111-8111-111111111111','person@example.com','hard_bounce',
  'test_harness','message-1','thread-1','{"repeat":true}'::jsonb
);
reset role;

do $$
declare n integer;
begin
  select count(*) into n from public.velora_email_suppressions
  where organization_id='11111111-1111-4111-8111-111111111111'
    and email_normalized='person@example.com' and reason='hard_bounce' and status='active';
  if n <> 1 then raise exception 'FAIL: suppression RPC was not idempotent (count=%)',n; end if;
  if not (select relrowsecurity from pg_class where oid='public.velora_email_suppressions'::regclass) then
    raise exception 'FAIL: suppression RLS is not enabled';
  end if;
  if not (select relrowsecurity from pg_class where oid='public.velora_email_delivery_review'::regclass) then
    raise exception 'FAIL: delivery review RLS is not enabled';
  end if;
end $$;

select 'PASS: migration, trigger authorization, contact-field protection, DNC lock, RLS grants, and suppression RPC' as result;
