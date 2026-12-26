-- Caller-supplied portal text, URLs and references are evidence candidates, not verified receipts.
-- Authenticated worker RPCs must never mark an application as submitted/receipt-detected.
alter table public.velora_submission_cases
  drop constraint if exists velora_submission_cases_status_check;
alter table public.velora_submission_cases
  add constraint velora_submission_cases_status_check
  check (status in (
    'draft','ready_for_review','queued','claimed','filled_waiting_review',
    'human_checkpoint','submission_unknown','receipt_candidate',
    'receipt_detected','submitted','withdrawn'
  ));

-- Direct authenticated table writes must not forge worker execution or submission evidence.
-- SECURITY DEFINER RPCs execute as their owner and remain the controlled write path.
create or replace function private.guard_job_application_execution_fields()
returns trigger
language plpgsql
set search_path=''
as $guard$
begin
  if current_user in ('anon','authenticated') then
    if tg_op='INSERT' then
      if coalesce(new.execution_state,'') in ('receipt_detected','submitted')
         or new.submitted_at is not null
         or new.submission_reference is not null
         or new.submission_evidence_url is not null
         or lower(btrim(coalesce(new.status,''))) in ('receipt_detected','submitted') then
        raise insufficient_privilege using message='Submission outcome and receipt fields can only be written by trusted execution functions';
      end if;
    elsif (coalesce(new.execution_state,'') in ('receipt_detected','submitted') and new.execution_state is distinct from old.execution_state)
       or new.execution_last_report is distinct from old.execution_last_report
       or new.submission_reference is distinct from old.submission_reference
       or new.submission_evidence_url is distinct from old.submission_evidence_url
       or new.submitted_at is distinct from old.submitted_at
       or (lower(btrim(coalesce(new.status,''))) in ('receipt_detected','submitted') and new.status is distinct from old.status) then
      raise insufficient_privilege using message='Submission outcome and receipt fields can only be written by trusted execution functions';
    end if;
  end if;
  return new;
end;
$guard$;

create or replace function private.guard_submission_case_receipt_fields()
returns trigger
language plpgsql
set search_path=''
as $guard$
begin
  if current_user in ('anon','authenticated') then
    if tg_op='INSERT' then
      if new.status in ('receipt_detected','submitted')
         or new.submitted_at is not null
         or new.submission_reference is not null
         or new.submission_evidence_url is not null then
        raise insufficient_privilege using message='Submission status and receipt fields can only be written by trusted execution functions';
      end if;
    elsif old.status in ('receipt_detected','submitted')
       or new.status in ('receipt_detected','submitted')
       or new.submitted_at is distinct from old.submitted_at
       or new.submission_reference is distinct from old.submission_reference
       or new.submission_evidence_url is distinct from old.submission_evidence_url
       or new.execution_report is distinct from old.execution_report then
      raise insufficient_privilege using message='Submission status and receipt fields can only be written by trusted execution functions';
    end if;
  end if;
  return new;
end;
$guard$;

drop trigger if exists guard_job_application_execution_fields on public.job_applications;
create trigger guard_job_application_execution_fields
before insert or update on public.job_applications
for each row execute function private.guard_job_application_execution_fields();

drop trigger if exists guard_submission_case_receipt_fields on public.velora_submission_cases;
create trigger guard_submission_case_receipt_fields
before insert or update on public.velora_submission_cases
for each row execute function private.guard_submission_case_receipt_fields();

revoke all on function private.guard_job_application_execution_fields() from public,anon,authenticated;
revoke all on function private.guard_submission_case_receipt_fields() from public,anon,authenticated;

create or replace function public.velora_report_browser_application_task(
  p_job_id uuid, p_worker_id text, p_report jsonb, p_outcome text
) returns jsonb
language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=auth.uid();
  v_job public.automation_jobs%rowtype;
  v_app_id uuid;
  v_app public.job_applications%rowtype;
  v_now timestamptz:=now();
begin
  if v_user is null then
    raise insufficient_privilege using message='Sign-in required';
  end if;
  if p_outcome is null or p_outcome not in ('filled','blocked','submission_unknown','receipt_candidate') then
    raise invalid_parameter_value using message='Unsupported execution outcome; receipt verification is not available through this authenticated RPC';
  end if;
  if p_outcome='receipt_candidate'
     and coalesce(p_report->>'confirmation_reference','')=''
     and coalesce(p_report->>'confirmation_url','') !~* '^https://' then
    raise invalid_parameter_value using message='A receipt candidate reference or HTTPS evidence URL is required';
  end if;

  select * into v_job
  from public.automation_jobs
  where id=p_job_id and task_family='application_submission'
    and status='running' and locked_by=p_worker_id
    and organization_id in (
      select organization_id from public.organization_members where user_id=v_user
    )
  for update;
  if not found then
    raise insufficient_privilege using message='Active task lease not found for this user and worker';
  end if;

  select (x->>'entity_id')::uuid into v_app_id
  from jsonb_array_elements(v_job.input_refs) x
  where x->>'entity_type'='job_application' limit 1;
  select * into v_app
  from public.job_applications
  where id=v_app_id and organization_id=v_job.organization_id and created_by=v_user
  for update;
  if not found then
    raise insufficient_privilege using message='Application not found or not owned by this user';
  end if;

  if p_outcome='filled' then
    update public.automation_jobs set status='completed',completed_at=v_now,locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','filled_waiting_review','last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),
      updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='filled_waiting_review',
      execution_last_report=coalesce(p_report,'{}'::jsonb),execution_last_error=null,updated_at=v_now
      where id=v_app_id;
  elsif p_outcome='blocked' then
    update public.automation_jobs set status='waiting_human',locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','human_checkpoint','last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),
      updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='human_checkpoint',
      execution_last_report=coalesce(p_report,'{}'::jsonb),updated_at=v_now where id=v_app_id;
  elsif p_outcome='submission_unknown' then
    update public.automation_jobs set status='waiting_human',locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','submission_unknown','automatic_retry_blocked',true,'last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),
      updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='submission_unknown',
      execution_last_report=coalesce(p_report,'{}'::jsonb),
      execution_last_error='Submission outcome is uncertain; automatic retry blocked.',updated_at=v_now
      where id=v_app_id;
  else
    update public.automation_jobs set status='waiting_human',locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','receipt_candidate','receipt_candidate',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),
      updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='receipt_candidate',
      submission_reference=nullif(p_report->>'confirmation_reference',''),
      submission_evidence_url=nullif(p_report->>'confirmation_url',''),
      execution_last_report=coalesce(p_report,'{}'::jsonb),updated_at=v_now where id=v_app_id;
  end if;

  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  values(v_job.organization_id,p_job_id,v_user,'browser_agent_'||p_outcome,
    'Browser agent reported an outcome; receipt candidates require independent verification',
    jsonb_build_object('application_id',v_app_id,'report',coalesce(p_report,'{}'::jsonb)));
  return jsonb_build_object('ok',true,'job_id',p_job_id,'application_id',v_app_id,
    'execution_state',p_outcome,'receipt_verified',false,
    'automatic_retry_blocked',p_outcome='submission_unknown');
end;
$function$;

create or replace function public.velora_report_submission_task(
  p_job_id uuid, p_worker_id text, p_outcome text, p_report jsonb default '{}'::jsonb
) returns jsonb
language plpgsql security definer set search_path=''
as $function$
declare
  v_user uuid:=auth.uid();
  v_job public.automation_jobs%rowtype;
  v_case public.velora_submission_cases%rowtype;
  v_case_id uuid;
  v_now timestamptz:=now();
begin
  if v_user is null then
    raise insufficient_privilege using message='Sign-in required';
  end if;
  if p_outcome is null or p_outcome not in ('filled','blocked','submission_unknown','receipt_candidate') then
    raise invalid_parameter_value using message='Unsupported outcome; receipt verification is not available through this authenticated RPC';
  end if;
  if p_outcome='receipt_candidate'
     and coalesce(p_report->>'confirmation_reference','')=''
     and coalesce(p_report->>'confirmation_url','') !~* '^https://' then
    raise invalid_parameter_value using message='Receipt candidate reference or HTTPS evidence URL required';
  end if;

  select * into v_job from public.automation_jobs j
  where j.id=p_job_id and j.task_family='submission_execution' and j.status='running'
    and j.locked_by=p_worker_id
    and j.organization_id in(select organization_id from public.organization_members where user_id=v_user)
  for update;
  if not found then
    raise insufficient_privilege using message='Active execution lease not found';
  end if;
  select (x->>'entity_id')::uuid into v_case_id
  from jsonb_array_elements(v_job.input_refs) x
  where x->>'entity_type'='submission_case' limit 1;
  select * into v_case from public.velora_submission_cases c
  where c.id=v_case_id and c.organization_id=v_job.organization_id and c.created_by=v_user
  for update;
  if not found then
    raise insufficient_privilege using message='Submission case not found';
  end if;

  update public.velora_submission_cases
  set status=case p_outcome
        when 'filled' then 'filled_waiting_review'
        when 'blocked' then 'human_checkpoint'
        when 'submission_unknown' then 'submission_unknown'
        when 'receipt_candidate' then 'receipt_candidate'
      end,
      execution_report=coalesce(p_report,'{}'::jsonb),
      execution_error=case when p_outcome='submission_unknown'
        then 'Uncertain submission outcome; automatic retry blocked.' else null end,
      submission_reference=case when p_outcome='receipt_candidate'
        then nullif(p_report->>'confirmation_reference','') else submission_reference end,
      submission_evidence_url=case when p_outcome='receipt_candidate'
        then nullif(p_report->>'confirmation_url','') else submission_evidence_url end,
      updated_at=v_now
  where id=v_case_id;

  update public.automation_jobs
  set status=case when p_outcome='filled' then 'completed' else 'waiting_human' end,
      completed_at=case when p_outcome='filled' then v_now else completed_at end,
      locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object(
        'execution_state',p_outcome,
        'receipt_verified',false,
        'automatic_retry_blocked',p_outcome='submission_unknown',
        'last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now
      ),
      updated_at=v_now
  where id=p_job_id;

  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  values(v_job.organization_id,p_job_id,v_user,'submission_agent_'||p_outcome,
    'Submission agent reported an outcome; receipt candidates require independent verification',
    jsonb_build_object('case_id',v_case_id,'report',coalesce(p_report,'{}'::jsonb)));
  return jsonb_build_object('ok',true,'case_id',v_case_id,
    'application_type',v_case.application_type,'status',p_outcome,
    'receipt_verified',false,
    'automatic_retry_blocked',p_outcome='submission_unknown');
end;
$function$;

revoke all on function public.velora_report_browser_application_task(uuid,text,jsonb,text) from public,anon;
grant execute on function public.velora_report_browser_application_task(uuid,text,jsonb,text) to authenticated;
revoke all on function public.velora_report_submission_task(uuid,text,text,jsonb) from public,anon;
grant execute on function public.velora_report_submission_task(uuid,text,text,jsonb) to authenticated;
