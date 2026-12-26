\set ON_ERROR_STOP on
begin;

do $$
begin
  if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
end $$;

create schema auth;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
create table public.organization_members (organization_id uuid, user_id uuid);
create table public.application_profiles (user_id uuid, automation_enabled boolean, run_when_online boolean);
create table public.job_applications (
  id uuid primary key, organization_id uuid, created_by uuid, role_title text,
  source_opportunity_id uuid, status text, application_route text,
  submission_route_verified boolean, verified_submission_url text, cv_document_id uuid,
  tailored_cv_draft text, execution_state text, execution_last_error text, updated_at timestamptz
);
create table public.velora_submission_cases (
  id uuid primary key, organization_id uuid, created_by uuid, application_type text, title text,
  status text, submission_route_verified boolean, verified_submission_url text,
  execution_job_id uuid, updated_at timestamptz
);
create table public.automation_jobs (
  id uuid primary key default gen_random_uuid(), organization_id uuid, created_by uuid,
  job_type text, title text, instructions text, input_refs jsonb, output jsonb,
  status text, priority integer, requires_human_approval boolean,
  idempotency_key text, task_family text, source_opportunity_id uuid,
  available_at timestamptz default now(), attempts integer default 0, max_attempts integer default 3,
  locked_at timestamptz, locked_by text, started_at timestamptz,
  approved_by uuid, approved_at timestamptz, approval_reason text,
  created_at timestamptz default now(), updated_at timestamptz,
  unique(organization_id,idempotency_key)
);
create function public.velora_sync_submission_cases() returns jsonb
  language sql security definer as $$ select '{"ok":true}'::jsonb $$;
create function public.velora_sync_submission_case_documents() returns jsonb
  language sql security definer as $$ select '{"ok":true}'::jsonb $$;

\set user_id '11111111-1111-4111-8111-111111111111'
\set organization_id '22222222-2222-4222-8222-222222222222'
\set browser_app_id '33333333-3333-4333-8333-333333333333'
\set submission_case_id '44444444-4444-4444-8444-444444444444'
\set second_browser_app_id '66666666-6666-4666-8666-666666666666'
\set second_submission_case_id '77777777-7777-4777-8777-777777777777'

insert into public.organization_members values (:'organization_id', :'user_id');
insert into public.application_profiles values (:'user_id', true, true);
insert into public.job_applications(
  id,organization_id,created_by,role_title,application_route,status,submission_route_verified,
  verified_submission_url,cv_document_id,tailored_cv_draft,execution_state
) values (
  :'browser_app_id',:'organization_id',:'user_id','Test role','Permitted browser workflow','Ready for review',
  true,'https://jobs.example.test/apply','55555555-5555-4555-8555-555555555555','Truthful tailored draft','ready'
);
insert into public.velora_submission_cases(
  id,organization_id,created_by,application_type,title,status,submission_route_verified,verified_submission_url
) values (
  :'submission_case_id',:'organization_id',:'user_id','job','Test submission','ready_for_review',true,'https://jobs.example.test/apply'
);

insert into public.automation_jobs(
  organization_id,created_by,job_type,title,instructions,input_refs,output,status,priority,
  requires_human_approval,idempotency_key,task_family
) values
(
  :'organization_id',:'user_id','application_draft','Browser test','Approval required',
  jsonb_build_array(jsonb_build_object('entity_type','job_application','entity_id',:'browser_app_id')),
  '{"execution_state":"queued","submission_allowed":false}','queued',70,true,
  'application-execution:'||:'browser_app_id','application_submission'
),
(
  :'organization_id',:'user_id','submission_execution','Submission test','Approval required',
  jsonb_build_array(jsonb_build_object('entity_type','submission_case','entity_id',:'submission_case_id')),
  '{"execution_state":"queued","submission_allowed":false}','queued',65,true,
  'submission-execution:'||:'submission_case_id','submission_execution'
);

\ir ../supabase/migrations/20261225170000_require_owner_approval_for_application_tasks.sql

do $$
declare v_count integer;
begin
  if (select count(*) from public.automation_jobs where status='waiting_human'
      and output->>'execution_state'='awaiting_human_approval') <> 2 then
    raise exception 'Existing unapproved queued tasks were not held for owner approval';
  end if;
  perform set_config('request.jwt.claim.sub', '11111111-1111-4111-8111-111111111111', false);
  select count(*) into v_count from public.velora_claim_browser_application_tasks('test-worker-0001',1);
  if v_count <> 0 then raise exception 'Browser queue claimed an unapproved task'; end if;
  select count(*) into v_count from public.velora_claim_submission_tasks('test-worker-0002',1);
  if v_count <> 0 then raise exception 'Submission queue claimed an unapproved task'; end if;
end $$;

update public.automation_jobs
set status='queued',approved_by=:'user_id',approved_at=now(),available_at=now()
where task_family in ('application_submission','submission_execution');

do $$
declare v_count integer;
begin
  select count(*) into v_count from public.velora_claim_browser_application_tasks('test-worker-0001',1);
  if v_count <> 1 then raise exception 'Owner-approved browser task was not claimable'; end if;
  select count(*) into v_count from public.velora_claim_submission_tasks('test-worker-0002',1);
  if v_count <> 1 then raise exception 'Owner-approved submission task was not claimable'; end if;
  if (select status from public.velora_submission_cases where id='44444444-4444-4444-8444-444444444444') <> 'claimed' then
    raise exception 'Approved submission case was not atomically marked claimed';
  end if;
end $$;

insert into public.job_applications(
  id,organization_id,created_by,role_title,application_route,status,submission_route_verified,
  verified_submission_url,cv_document_id,tailored_cv_draft,execution_state
) values (
  :'second_browser_app_id',:'organization_id',:'user_id','Second test role','Permitted browser workflow','Ready for review',
  true,'https://jobs.example.test/second','88888888-8888-4888-8888-888888888888','Truthful tailored draft','ready'
);
insert into public.velora_submission_cases(
  id,organization_id,created_by,application_type,title,status,submission_route_verified,verified_submission_url
) values (
  :'second_submission_case_id',:'organization_id',:'user_id','grant','Second test submission','ready_for_review',true,'https://grants.example.test/apply'
);

do $$
declare v_count integer;
begin
  select count(*) into v_count from public.velora_claim_browser_application_tasks('test-worker-0003',1);
  if v_count <> 0 then raise exception 'New browser task bypassed workspace approval'; end if;
  select count(*) into v_count from public.velora_claim_submission_tasks('test-worker-0004',1);
  if v_count <> 0 then raise exception 'New submission task bypassed workspace approval'; end if;
  if (select count(*) from public.automation_jobs where task_family in ('application_submission','submission_execution')
      and status='waiting_human' and approved_at is null) <> 2 then
    raise exception 'New execution tasks were not placed in the owner-approval queue';
  end if;
end $$;

rollback;
