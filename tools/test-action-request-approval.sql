\set ON_ERROR_STOP on
-- Isolated PostgreSQL harness for owner-only action approval.
-- Never point this script at production.

do $roles$
begin
  if not exists (select 1 from pg_roles where rolname='anon') then
    create role anon nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname='authenticated') then
    create role authenticated nologin;
  end if;
  if not exists (select 1 from pg_roles where rolname='service_role') then
    create role service_role nologin bypassrls;
  end if;
end;
$roles$;

create schema if not exists auth;
create table if not exists auth.users (id uuid primary key);
create function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
grant usage on schema auth to authenticated, service_role;
grant execute on function auth.role() to authenticated, service_role;
grant execute on function auth.uid() to authenticated, service_role;

create table public.organizations (
  id uuid primary key,
  owner_id uuid not null references auth.users(id)
);
create table public.organization_members (
  organization_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id),
  role text not null,
  primary key (organization_id,user_id)
);
create table public.velora_action_requests (
  id uuid primary key,
  organization_id uuid not null references public.organizations(id),
  created_by uuid not null references auth.users(id),
  action_type text not null,
  title text not null,
  payload jsonb not null default '{}'::jsonb,
  status text not null check (status in ('draft','pending_approval','approved','rejected','executing','completed','failed','cancelled','queued','sending','executed','send_uncertain')),
  risk_level text not null default 'normal',
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  executed_at timestamptz,
  idempotency_key text,
  result jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
,
  unique (organization_id, idempotency_key)
);

alter table public.velora_action_requests enable row level security;
create policy "workspace members read action requests"
  on public.velora_action_requests for select to authenticated
  using (exists (select 1 from public.organization_members m
    where m.organization_id=velora_action_requests.organization_id
      and m.user_id=(select auth.uid())));
create policy "creators create own action requests"
  on public.velora_action_requests for insert to authenticated
  with check (created_by=(select auth.uid()) and exists (
    select 1 from public.organization_members m
    where m.organization_id=velora_action_requests.organization_id
      and m.user_id=(select auth.uid())));
create policy "workspace owners update action requests"
  on public.velora_action_requests for update to authenticated
  using (exists (select 1 from public.organizations o
    where o.id=velora_action_requests.organization_id and o.owner_id=(select auth.uid())))
  with check (exists (select 1 from public.organizations o
    where o.id=velora_action_requests.organization_id and o.owner_id=(select auth.uid())));

grant select on public.organization_members to authenticated;
grant select, insert, update on public.velora_action_requests to authenticated;
grant references, trigger, truncate on public.velora_action_requests to anon;
grant select, insert, update on public.velora_action_requests to service_role;

insert into auth.users(id) values
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
insert into public.organizations(id,owner_id)
values ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
insert into public.organization_members(organization_id,user_id,role) values
 ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','owner'),
 ('11111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','member');
insert into public.velora_action_requests(id,organization_id,created_by,action_type,title,status)
values
 ('44444444-4444-4444-8444-444444444444','11111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','email','Owner approval fixture','pending_approval'),
 ('55555555-5555-4555-8555-555555555555','11111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','email','Owner rejection fixture','pending_approval');

\i supabase/migrations/20261225160000_enforce_action_request_owner_decisions.sql

-- Privilege and function hardening assertions.
do $assertions$
declare v_oid oid; v_config text[];
begin
  if has_table_privilege('authenticated','public.velora_action_requests','UPDATE') then
    raise exception 'FAIL: authenticated retains direct UPDATE';
  end if;
  if has_table_privilege('anon','public.velora_action_requests','TRUNCATE')
     or has_table_privilege('anon','public.velora_action_requests','TRIGGER')
     or has_table_privilege('anon','public.velora_action_requests','REFERENCES') then
    raise exception 'FAIL: anon retains structural privileges';
  end if;
  if not has_table_privilege('authenticated','public.velora_action_requests','SELECT')
     or not has_table_privilege('authenticated','public.velora_action_requests','INSERT') then
    raise exception 'FAIL: authenticated read/create privileges were removed';
  end if;
  if exists (select 1 from pg_policies where schemaname='public'
      and tablename='velora_action_requests' and cmd='UPDATE') then
    raise exception 'FAIL: direct UPDATE RLS policy remains';
  end if;
  v_oid := to_regprocedure('public.velora_decide_action_request(uuid,text)');
  if v_oid is null then raise exception 'FAIL: decision RPC missing'; end if;
  select proconfig into v_config from pg_proc where oid=v_oid;
  if not (select prosecdef from pg_proc where oid=v_oid) then
    raise exception 'FAIL: decision RPC is not SECURITY DEFINER';
  end if;
  if not exists (select 1 from unnest(v_config) as cfg where cfg like 'search_path=%') then
    raise exception 'FAIL: decision RPC search_path is not pinned';
  end if;
  if not has_function_privilege('authenticated','public.velora_decide_action_request(uuid,text)','EXECUTE') then
    raise exception 'FAIL: authenticated cannot call decision RPC';
  end if;
  if has_function_privilege('anon','public.velora_decide_action_request(uuid,text)','EXECUTE') then
    raise exception 'FAIL: anon can call decision RPC';
  end if;
end;
$assertions$;

-- Non-owner cannot directly update, insert a pre-approved action, or approve via RPC.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
do $member_tests$
begin

  -- Match the application preparer's authenticated upsert(..., ignoreDuplicates: true).
  -- INSERT ... ON CONFLICT DO NOTHING must work without authenticated UPDATE.
  insert into public.velora_action_requests(
    id,organization_id,created_by,action_type,title,status,idempotency_key
  ) values (
    '88888888-8888-4888-8888-888888888888',
    '11111111-1111-4111-8111-111111111111',
    auth.uid(),'email','Application preparer queue insert','queued',
    'job-application-email-v1:application-fixture'
  ) on conflict (organization_id,idempotency_key) do nothing;

  insert into public.velora_action_requests(
    id,organization_id,created_by,action_type,title,status,idempotency_key
  ) values (
    '99999999-9999-4999-8999-999999999999',
    '11111111-1111-4111-8111-111111111111',
    auth.uid(),'email','Duplicate application preparer queue insert','queued',
    'job-application-email-v1:application-fixture'
  ) on conflict (organization_id,idempotency_key) do nothing;

  if not exists (select 1 from public.velora_action_requests
    where id='88888888-8888-4888-8888-888888888888'
      and status='queued'
      and idempotency_key='job-application-email-v1:application-fixture') then
    raise exception 'FAIL: authenticated application-preparer insert did not persist';
  end if;
  if exists (select 1 from public.velora_action_requests
    where id='99999999-9999-4999-8999-999999999999') then
    raise exception 'FAIL: duplicate-ignore upsert created a second action';
  end if;

  begin
    update public.velora_action_requests set status='approved'
    where id='44444444-4444-4444-8444-444444444444';
    raise exception 'FAIL: direct authenticated UPDATE unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into public.velora_action_requests(id,organization_id,created_by,action_type,title,status,approved_by,approved_at)
    values ('66666666-6666-4666-8666-666666666666','11111111-1111-4111-8111-111111111111',
      auth.uid(),'email','Forged approval','approved',auth.uid(),now());
    raise exception 'FAIL: client inserted pre-approved action';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.velora_decide_action_request('44444444-4444-4444-8444-444444444444','approved');
    raise exception 'FAIL: non-owner approved action';
  exception when insufficient_privilege then null;
  end;
end;
$member_tests$;
reset role;

-- Workspace owner may approve/reject only pending actions; identity/time are stamped by the RPC.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
select public.velora_decide_action_request('44444444-4444-4444-8444-444444444444','approved');
select public.velora_decide_action_request('55555555-5555-4555-8555-555555555555','rejected');
-- Verify resulting rows as the database test owner, outside authenticated RLS context.
reset role;
do $owner_tests$
begin
  if not exists (select 1 from public.velora_action_requests
    where id='44444444-4444-4444-8444-444444444444'
      and status='approved'
      and approved_by='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
      and approved_at is not null) then
    raise exception 'FAIL: owner approval was not stamped correctly';
  end if;
  if not exists (select 1 from public.velora_action_requests
    where id='55555555-5555-4555-8555-555555555555'
      and status='rejected' and approved_by is null and approved_at is null) then
    raise exception 'FAIL: owner rejection did not preserve rejection semantics';
  end if;
  begin
    perform public.velora_decide_action_request('44444444-4444-4444-8444-444444444444','rejected');
    raise exception 'FAIL: already-decided action was changed a second time';
  exception when insufficient_privilege then null;
  end;
end;
$owner_tests$;
reset role;

-- Service-role backend insert remains trusted and is not blocked by the client-only insert guard.
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
insert into public.velora_action_requests(id,organization_id,created_by,action_type,title,status)
values ('77777777-7777-4777-8777-777777777777','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','email','Service role queue fixture','queued');
reset role;

select 'PASS: action-request owner RPC, client insert guard, direct-update revocation, and backend insert path' as result;
