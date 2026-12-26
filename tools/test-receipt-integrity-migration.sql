-- Isolated PostgreSQL 17 integration test for receipt candidate migration.
\set ON_ERROR_STOP on

do $$ begin create role anon nologin; exception when duplicate_object then null; end $$;
do $$ begin create role authenticated nologin; exception when duplicate_object then null; end $$;
do $$ begin create role service_role nologin; exception when duplicate_object then null; end $$;
create schema if not exists private;
create schema if not exists auth;

create or replace function auth.uid()
returns uuid language sql stable
as $$ select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid $$;
grant usage on schema auth, private, public to authenticated;
grant execute on function auth.uid() to authenticated;

create table public.organization_members(
  organization_id uuid not null, user_id uuid not null
);
create table public.automation_jobs(
  id uuid primary key, task_family text not null, status text not null,
  locked_by text, organization_id uuid not null, input_refs jsonb not null default '[]',
  locked_at timestamptz, completed_at timestamptz, output jsonb, updated_at timestamptz
);
create table public.job_applications(
  id uuid primary key, organization_id uuid not null, created_by uuid not null,
  status text not null, submitted_at timestamptz, submission_reference text,
  submission_evidence_url text, execution_state text,
  execution_last_report jsonb, execution_last_error text, updated_at timestamptz
);
create table public.velora_submission_cases(
  id uuid primary key, organization_id uuid not null, created_by uuid not null,
  status text not null, application_type text not null, execution_report jsonb,
  execution_error text, submission_reference text, submission_evidence_url text,
  submitted_at timestamptz, updated_at timestamptz,
  constraint velora_submission_cases_status_check check(status in ('draft','ready_for_review','queued','claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_candidate','receipt_detected','submitted','withdrawn'))
);
create table public.automation_job_events(
  organization_id uuid, job_id uuid, actor_id uuid, event_type text,
  message text, details jsonb
);

grant select,insert,update,delete on public.organization_members, public.automation_jobs,
 public.job_applications, public.velora_submission_cases, public.automation_job_events to authenticated;

insert into public.organization_members values
('10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001');
insert into public.job_applications(id,organization_id,created_by,status,execution_state)
values('30000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',
'20000000-0000-0000-0000-000000000001','Ready for review','ready');
insert into public.velora_submission_cases(id,organization_id,created_by,status,application_type)
values('40000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001',
'20000000-0000-0000-0000-000000000001','human_checkpoint','job');
insert into public.automation_jobs(id,task_family,status,locked_by,organization_id,input_refs)
values
('50000000-0000-0000-0000-000000000001','application_submission','running','worker-a',
'10000000-0000-0000-0000-000000000001',
'[{"entity_type":"job_application","entity_id":"30000000-0000-0000-0000-000000000001"}]'),
('60000000-0000-0000-0000-000000000001','submission_execution','running','worker-b',
'10000000-0000-0000-0000-000000000001',
'[{"entity_type":"submission_case","entity_id":"40000000-0000-0000-0000-000000000001"}]');

\ir ../supabase/migrations/20261226090000_receipt_candidate_integrity.sql

set role authenticated;
select set_config('request.jwt.claim.sub','20000000-0000-0000-0000-000000000001',false);

do $$
begin
  begin
    update public.job_applications set execution_state='receipt_detected'
    where id='30000000-0000-0000-0000-000000000001';
    raise exception 'direct receipt_detected update unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.job_applications set execution_last_report='{"forged":true}'::jsonb
    where id='30000000-0000-0000-0000-000000000001';
    raise exception 'direct execution report update unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.job_applications set submission_reference='forged-reference'
    where id='30000000-0000-0000-0000-000000000001';
    raise exception 'direct application receipt update unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.velora_submission_cases set status='submitted'
    where id='40000000-0000-0000-0000-000000000001';
    raise exception 'direct submission case status update unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
  begin
    update public.velora_submission_cases set submission_reference='forged-reference'
    where id='40000000-0000-0000-0000-000000000001';
    raise exception 'direct submission case receipt update unexpectedly succeeded';
  exception when insufficient_privilege then null;
  end;
end $$;

do $$
declare result jsonb;
begin
  begin
    perform public.velora_report_browser_application_task(
      '50000000-0000-0000-0000-000000000001','worker-a','{}'::jsonb,'receipt_detected');
    raise exception 'authenticated browser RPC unexpectedly accepted receipt_detected';
  exception when invalid_parameter_value then null;
  end;
  result:=public.velora_report_browser_application_task(
    '50000000-0000-0000-0000-000000000001','worker-a',
    '{"confirmation_reference":"candidate-123"}'::jsonb,'receipt_candidate');
  if result->>'receipt_verified'<>'false' then
    raise exception 'browser RPC did not return receipt_verified=false';
  end if;
  if (select execution_state from public.job_applications
      where id='30000000-0000-0000-0000-000000000001')<>'receipt_candidate' then
    raise exception 'browser RPC did not persist receipt_candidate state';
  end if;
  if (select status from public.job_applications
      where id='30000000-0000-0000-0000-000000000001')<>'Ready for review' then
    raise exception 'browser RPC unexpectedly marked application Submitted';
  end if;
end $$;

do $$
declare result jsonb;
begin
  begin
    perform public.velora_report_submission_task(
      '60000000-0000-0000-0000-000000000001','worker-b','receipt_detected','{}'::jsonb);
    raise exception 'authenticated submission RPC unexpectedly accepted receipt_detected';
  exception when invalid_parameter_value then null;
  end;
  result:=public.velora_report_submission_task(
    '60000000-0000-0000-0000-000000000001','worker-b','receipt_candidate',
    '{"confirmation_reference":"candidate-456"}'::jsonb);
  if result->>'receipt_verified'<>'false' then
    raise exception 'submission RPC did not return receipt_verified=false';
  end if;
  if (select status from public.velora_submission_cases
      where id='40000000-0000-0000-0000-000000000001')<>'receipt_candidate' then
    raise exception 'submission RPC did not persist receipt_candidate status';
  end if;
end $$;

reset role;
select 'receipt candidate migration integration tests passed' as result;
