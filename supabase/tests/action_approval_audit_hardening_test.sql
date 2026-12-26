\set ON_ERROR_STOP on
-- Disposable PostgreSQL 17 regression test. Never run against production.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;

create schema auth;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
create function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;

create table public.organizations (
  id uuid primary key,
  owner_id uuid not null,
  created_at timestamptz not null default now()
);
create table public.organization_members (
  organization_id uuid not null references public.organizations(id),
  user_id uuid not null,
  primary key (organization_id,user_id)
);
create table public.velora_communication_policies (
  organization_id uuid primary key references public.organizations(id),
  email_enabled boolean not null default false,
  auto_send_enabled boolean not null default false,
  auto_negotiate_enabled boolean not null default false,
  approval_required_for_external_messages boolean not null default true,
  max_auto_emails_per_day integer not null default 0
);
create table public.velora_action_requests (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  created_by uuid not null,
  application_id uuid,
  action_type text not null,
  status text not null default 'pending_approval',
  title text not null,
  recipient text,
  subject text,
  message_body text,
  target_url text,
  payload jsonb not null default '{}'::jsonb,
  risk_level text not null default 'normal',
  requires_human_approval boolean not null default true,
  approved_by uuid,
  approved_at timestamptz,
  executed_at timestamptz,
  result jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.velora_action_audit (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  action_request_id uuid references public.velora_action_requests(id),
  actor_id uuid not null,
  event_type text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.velora_action_requests enable row level security;
alter table public.velora_action_audit enable row level security;

create policy org_select_owner on public.organizations for select to authenticated
  using (owner_id = (select auth.uid()));
create policy org_member_select on public.organization_members for select to authenticated
  using (user_id = (select auth.uid()));
create policy action_member_select on public.velora_action_requests for select to authenticated
  using (exists (select 1 from public.organization_members m where m.organization_id=velora_action_requests.organization_id and m.user_id=(select auth.uid())));
create policy action_member_insert on public.velora_action_requests for insert to authenticated
  with check (created_by=(select auth.uid()) and exists (select 1 from public.organization_members m where m.organization_id=velora_action_requests.organization_id and m.user_id=(select auth.uid())));
create policy action_owner_update on public.velora_action_requests for update to authenticated
  using (exists (select 1 from public.organizations o where o.id=velora_action_requests.organization_id and o.owner_id=(select auth.uid())))
  with check (exists (select 1 from public.organizations o where o.id=velora_action_requests.organization_id and o.owner_id=(select auth.uid())));
create policy audit_member_select on public.velora_action_audit for select to authenticated
  using (exists (select 1 from public.organization_members m where m.organization_id=velora_action_audit.organization_id and m.user_id=(select auth.uid())));
create policy "members create action audit" on public.velora_action_audit for insert to authenticated
  with check (actor_id=(select auth.uid()));

grant usage on schema auth to authenticated;
grant execute on function auth.uid(), auth.role() to authenticated;
grant select on public.organizations, public.organization_members to authenticated;
grant select,insert,update on public.velora_action_requests to authenticated;
grant select,insert,update,delete,truncate,references,trigger on public.velora_action_audit to authenticated;
grant select,insert,update,delete,truncate,references,trigger on public.velora_action_requests to anon;
grant select,insert,update,delete,truncate,references,trigger on public.velora_action_audit to anon;
grant all on public.velora_action_requests, public.velora_action_audit to service_role;

insert into public.organizations(id,owner_id)
values ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
insert into public.organization_members(organization_id,user_id) values
 ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
 ('11111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');

\ir ../migrations/20261226180000_harden_action_approval_and_audit.sql

-- A member's forged approval/execution values are neutralized on INSERT.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
insert into public.velora_action_requests(
  id,organization_id,created_by,action_type,title,status,requires_human_approval,
  approved_by,approved_at,executed_at,result
) values (
  '22222222-2222-4222-8222-222222222222',
  '11111111-1111-4111-8111-111111111111',
  'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
  'email','Forged request','approved',false,
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',now(),now(),'{"sent":true}'::jsonb
);

do $regression_block_1$
begin
  if not exists (
    select 1 from public.velora_action_requests
    where id='22222222-2222-4222-8222-222222222222'
      and status='pending_approval'
      and requires_human_approval is true
      and approved_by is null and approved_at is null
      and executed_at is null and result is null
  ) then raise exception 'FAIL: client-supplied approval metadata was not neutralized'; end if;

  if has_table_privilege('authenticated','public.velora_action_requests','TRUNCATE')
     or has_table_privilege('authenticated','public.velora_action_audit','TRUNCATE')
     or has_table_privilege('anon','public.velora_action_requests','TRUNCATE')
     or has_table_privilege('anon','public.velora_action_audit','TRUNCATE') then
    raise exception 'FAIL: anon/authenticated retain TRUNCATE';
  end if;

  begin
    insert into public.velora_action_audit(organization_id,action_request_id,actor_id,event_type,details)
    values ('11111111-1111-4111-8111-111111111111',
      '22222222-2222-4222-8222-222222222222',
      'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','human_approved','{"forged":true}');
    raise exception 'FAIL: member inserted protected audit event';
  exception when insufficient_privilege then null;
  end;
end $regression_block_1$;
reset role;

-- The trigger records request creation even though the client cannot write audit rows.
do $regression_block_2$
begin
  if not exists (
    select 1 from public.velora_action_audit
    where action_request_id='22222222-2222-4222-8222-222222222222'
      and event_type='action_requested'
      and actor_id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'
  ) then raise exception 'FAIL: request creation audit event missing'; end if;
end $regression_block_2$;

-- Pending-action edits are audited by field name without copying private content.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
update public.velora_action_requests
set title='Reviewed request title', message_body='private message body must not enter audit'
where id='22222222-2222-4222-8222-222222222222';

do $regression_block_3$
declare
  v_details jsonb;
begin
  select details into v_details from public.velora_action_audit
  where action_request_id='22222222-2222-4222-8222-222222222222'
    and event_type='action_content_updated'
  order by created_at desc limit 1;
  if v_details is null
     or not (v_details->'changed_fields' ? 'title')
     or not (v_details->'changed_fields' ? 'message_body')
     or v_details::text like '%private message body must not enter audit%' then
    raise exception 'FAIL: pending content edit audit is missing, incomplete, or contains private content';
  end if;

  begin
    update public.velora_action_requests
    set result='{"forged":"client result"}'::jsonb
    where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: authenticated owner changed trusted action result';
  exception when insufficient_privilege then null;
  end;
end $regression_block_3$;

-- Only the owner can approve; the transition automatically creates the audit event.
update public.velora_action_requests
set status='approved', approved_by=auth.uid(), approved_at=now()
where id='22222222-2222-4222-8222-222222222222';
do $regression_block_4$
begin
  if not exists (
    select 1 from public.velora_action_audit
    where action_request_id='22222222-2222-4222-8222-222222222222'
      and event_type='human_approved'
      and actor_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
      and details->>'approval_digest' = (
        select approval_digest from public.velora_action_requests
        where id='22222222-2222-4222-8222-222222222222'
      )
  ) then raise exception 'FAIL: owner approval audit event or digest missing'; end if;
  if (select approval_digest from public.velora_action_requests
      where id='22222222-2222-4222-8222-222222222222') is null then
    raise exception 'FAIL: owner approval digest was not stored';
  end if;

  begin
    update public.velora_action_requests set message_body='tampered after approval'
    where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: approved action content was mutable';
  exception when insufficient_privilege then null;
  end;
end $regression_block_4$;

-- Service-role workers cannot rewrite approved content or manufacture approval.
reset role;
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
do $service_role_content_guard$
begin
  begin
    update public.velora_action_requests
    set message_body='trusted worker tamper attempt'
    where id='22222222-2222-4222-8222-222222222222';
    raise exception 'FAIL: service_role changed approved content';
  exception when insufficient_privilege then null;
  end;
end
$service_role_content_guard$;
reset role;
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);

select public.velora_record_policy_audit(
  '11111111-1111-4111-8111-111111111111',
  '{"email_enabled":false}'::jsonb
);
reset role;

do $regression_block_5$
begin
  if not exists (
    select 1 from public.velora_action_audit
    where event_type='communication_policy_updated'
      and organization_id='11111111-1111-4111-8111-111111111111'
      and actor_id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
  ) then raise exception 'FAIL: owner policy audit RPC did not record event'; end if;
end $regression_block_5$;


-- Client roles cannot invoke digest verification or provider-finalization RPCs.
do $regression_block_6$
begin
  if has_function_privilege('authenticated',
    'public.velora_verify_action_approval(uuid)','EXECUTE')
     or has_function_privilege('anon',
    'public.velora_verify_action_approval(uuid)','EXECUTE') then
    raise exception 'FAIL: client role can execute approval digest verification';
  end if;
  if has_function_privilege('authenticated',
    'public.velora_finalize_action_email_send(uuid,text,text,uuid)','EXECUTE')
     or has_function_privilege('anon',
    'public.velora_finalize_action_email_send(uuid,text,text,uuid)','EXECUTE') then
    raise exception 'FAIL: client role can execute trusted email finalizer';
  end if;
  if has_function_privilege('authenticated',
    'public.velora_claim_approved_email_action(uuid)','EXECUTE')
     or has_function_privilege('anon',
    'public.velora_claim_approved_email_action(uuid)','EXECUTE') then
    raise exception 'FAIL: client role can execute trusted approval claim';
  end if;
end $regression_block_6$;

set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
do $regression_block_7$
begin
  if public.velora_verify_action_approval('22222222-2222-4222-8222-222222222222') is not true then
    raise exception 'FAIL: valid owner approval digest did not verify';
  end if;
end $regression_block_7$;
reset role;

-- Client roles cannot invoke the provider-finalization RPC.
do $regression_block_8$
begin
  if has_function_privilege('authenticated',
    'public.velora_finalize_action_email_send(uuid,text,text,uuid)','EXECUTE')
     or has_function_privilege('anon',
    'public.velora_finalize_action_email_send(uuid,text,text,uuid)','EXECUTE') then
    raise exception 'FAIL: client role can execute trusted email finalizer';
  end if;
end $regression_block_8$;

-- Force audit insertion to fail and prove the action status update rolls back atomically.
create function public.test_reject_email_sent_audit()
returns trigger language plpgsql as $$
begin
  if new.event_type in ('email_sent','email_auto_sent') then
    raise exception 'injected audit failure';
  end if;
  return new;
end;
$$;
create trigger test_reject_email_sent_audit
before insert on public.velora_action_audit
for each row execute function public.test_reject_email_sent_audit();

set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
do $approved_atomic_claim$
begin
  if public.velora_claim_approved_email_action('22222222-2222-4222-8222-222222222222') is not true then
    raise exception 'FAIL: digest-bound approved action could not be atomically claimed';
  end if;
end
$approved_atomic_claim$;

do $regression_block_9$
begin
  begin
    perform public.velora_finalize_action_email_send(
      '22222222-2222-4222-8222-222222222222',
      'gmail-message-rollback-test',
      'gmail-thread-rollback-test',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
    );
    raise exception 'FAIL: injected audit failure did not abort finalization';
  exception when others then
    if sqlerrm = 'FAIL: injected audit failure did not abort finalization' then raise; end if;
  end;
  if not exists (
    select 1 from public.velora_action_requests
    where id='22222222-2222-4222-8222-222222222222' and status='sending' and executed_at is null
  ) then
    raise exception 'FAIL: action update was not rolled back with audit failure';
  end if;
end $regression_block_9$;

-- Trigger DDL requires the database owner, not service_role.
reset role;
reset role;
drop trigger test_reject_email_sent_audit on public.velora_action_audit;
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
select public.velora_finalize_action_email_send(
  '22222222-2222-4222-8222-222222222222',
  'gmail-message-confirmed',
  'gmail-thread-confirmed',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
);
reset role;

do $regression_block_10$
begin
  if not exists (
    select 1 from public.velora_action_requests
    where id='22222222-2222-4222-8222-222222222222'
      and status='executed' and executed_at is not null
      and result->>'provider_message_id'='gmail-message-confirmed'
  ) then raise exception 'FAIL: trusted email finalizer did not mark action executed'; end if;
  if not exists (
    select 1 from public.velora_action_audit
    where action_request_id='22222222-2222-4222-8222-222222222222'
      and event_type='email_sent'
      and details->>'provider_message_id'='gmail-message-confirmed'
  ) then raise exception 'FAIL: trusted email finalizer did not write matching audit event'; end if;
end $regression_block_10$;

-- Privileged application workers can append/read audit events, but cannot mutate history.
do $audit_priv_check$
begin
  if has_table_privilege('service_role','public.velora_action_audit','UPDATE')
     or has_table_privilege('service_role','public.velora_action_audit','DELETE')
     or has_table_privilege('service_role','public.velora_action_audit','TRUNCATE') then
    raise exception 'FAIL: service_role retains audit mutation privileges';
  end if;
end
$audit_priv_check$;

-- Even an accidental future re-grant cannot bypass the append-only triggers.
grant update, delete, truncate on public.velora_action_audit to service_role;
set role service_role;
do $audit_mutation_check$
begin
  begin
    update public.velora_action_audit set details='{"tampered":true}'::jsonb
    where event_type='action_requested';
    raise exception 'FAIL: service_role updated an audit row';
  exception when insufficient_privilege then null;
  end;
  begin
    delete from public.velora_action_audit where event_type='action_requested';
    raise exception 'FAIL: service_role deleted an audit row';
  exception when insufficient_privilege then null;
  end;
  begin
    execute 'truncate table public.velora_action_audit';
    raise exception 'FAIL: service_role truncated the audit table';
  exception when insufficient_privilege then null;
  end;
end
$audit_mutation_check$;
reset role;
revoke update, delete, truncate on public.velora_action_audit from service_role;

select 'PASS: action approval and audit integrity regression tests' as result;


-- Trusted automatic enqueue is separate from browser-created actions.
insert into public.velora_communication_policies(
  organization_id,email_enabled,auto_send_enabled,auto_negotiate_enabled,
  approval_required_for_external_messages,max_auto_emails_per_day
) values (
  '11111111-1111-4111-8111-111111111111',true,true,false,false,1
);
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
insert into public.velora_action_requests(
  id,organization_id,created_by,action_type,status,title,recipient,subject,message_body,
  payload,risk_level,requires_human_approval
) values (
  '33333333-3333-4333-8333-333333333333',
  '11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  'email','queued','Trusted business outreach',
  'public-contact@example.org','Partnership enquiry','A factual introductory message.',
  '{"auto_send_category":"business_outreach","prospect_id":"44444444-4444-4444-8444-444444444444"}'::jsonb,
  'normal',false
);
select public.velora_authorize_auto_email_action('33333333-3333-4333-8333-333333333333');
do $auto_claim_test$
begin
  if public.velora_claim_auto_email_action('33333333-3333-4333-8333-333333333333') is not true then
    raise exception 'FAIL: valid server-authorized automatic action was not claimed';
  end if;
end $auto_claim_test$;

-- A second authorization can be created, but the atomic daily-cap claim must
-- refuse it after the first accepted provider message consumes the sole slot.
insert into public.velora_action_requests(
  id,organization_id,created_by,action_type,status,title,recipient,subject,message_body,
  payload,risk_level,requires_human_approval
) values (
  '55555555-5555-4555-8555-555555555555',
  '11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
  'email','queued','Second trusted business outreach',
  'another-public-contact@example.org','Another partnership enquiry','A second factual introductory message.',
  '{"auto_send_category":"business_outreach","prospect_id":"66666666-6666-4666-8666-666666666666"}'::jsonb,
  'normal',false
);
select public.velora_authorize_auto_email_action('55555555-5555-4555-8555-555555555555');
reset role;
create trigger test_reject_auto_email_sent_audit
before insert on public.velora_action_audit
for each row execute function public.test_reject_email_sent_audit();
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
do $regression_block_12$
begin
  if public.velora_claim_auto_email_action('55555555-5555-4555-8555-555555555555') is not false then
    raise exception 'FAIL: daily cap allowed a second concurrent/extra send';
  end if;
end $regression_block_12$;

-- Injected audit failure must roll back the automatic sender's action update.
do $regression_block_13$
begin
  begin
    perform public.velora_finalize_auto_email_send(
      '33333333-3333-4333-8333-333333333333',
      'gmail-auto-rollback-test','gmail-auto-thread-test',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
    );
    raise exception 'FAIL: automatic finalizer ignored injected audit failure';
  exception when others then
    if sqlerrm = 'FAIL: automatic finalizer ignored injected audit failure' then raise; end if;
  end;
  if not exists (
    select 1 from public.velora_action_requests
    where id='33333333-3333-4333-8333-333333333333'
      and status='sending' and executed_at is null
  ) then raise exception 'FAIL: automatic finalizer did not roll back action update'; end if;
end $regression_block_13$;
reset role;
drop trigger test_reject_auto_email_sent_audit on public.velora_action_audit;

set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
select public.velora_finalize_auto_email_send(
  '33333333-3333-4333-8333-333333333333',
  'gmail-auto-confirmed','gmail-auto-thread-confirmed',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'
);
reset role;

do $regression_block_14$
begin
  if not exists (
    select 1 from public.velora_action_requests
    where id='33333333-3333-4333-8333-333333333333'
      and status='executed' and executed_at is not null
      and result->>'provider_message_id'='gmail-auto-confirmed'
  ) then raise exception 'FAIL: automatic finalizer did not mark action executed'; end if;
  if not exists (
    select 1 from public.velora_action_audit
    where action_request_id='33333333-3333-4333-8333-333333333333'
      and event_type='email_auto_sent'
      and details->>'provider_message_id'='gmail-auto-confirmed'
  ) then raise exception 'FAIL: automatic finalizer did not record daily-limit event'; end if;
  if has_table_privilege('service_role','public.velora_auto_email_authorizations','UPDATE')
     or has_table_privilege('authenticated','public.velora_auto_email_authorizations','INSERT') then
    raise exception 'FAIL: automatic authorization table is directly mutable by application roles';
  end if;
end $regression_block_14$;
