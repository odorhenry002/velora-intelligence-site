-- Durable browser execution queue: application-level idempotency, verified routes, leases and evidence-backed reports.
alter table public.job_applications
  add column if not exists verified_submission_url text,
  add column if not exists submission_route_verified boolean not null default false,
  add column if not exists submission_route_verified_at timestamptz,
  add column if not exists portal_provider text,
  add column if not exists portal_adapter_version text,
  add column if not exists adapter_verified boolean not null default false,
  add column if not exists adapter_verified_at timestamptz,
  add column if not exists adapter_verification_evidence jsonb not null default '{}'::jsonb,
  add column if not exists supporting_document_ids uuid[] not null default '{}',
  add column if not exists execution_state text not null default 'not_queued',
  add column if not exists execution_last_error text,
  add column if not exists execution_last_report jsonb not null default '{}'::jsonb;

do $$ begin
  if not exists (select 1 from pg_constraint where conname='job_applications_verified_submission_url_https') then
    alter table public.job_applications add constraint job_applications_verified_submission_url_https
      check (verified_submission_url is null or verified_submission_url ~* '^https://') not valid;
  end if;
end $$;
alter table public.job_applications validate constraint job_applications_verified_submission_url_https;
create index if not exists job_applications_browser_execution_idx
  on public.job_applications (organization_id, created_by, status, updated_at)
  where status='Ready for review' and submission_route_verified=true;

create or replace function public.velora_claim_browser_application_tasks(p_worker_id text,p_limit integer default 1)
returns setof public.automation_jobs
language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_limit integer:=least(greatest(coalesce(p_limit,1),1),3);
begin
  if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
  if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then
    raise invalid_parameter_value using message='A worker identifier between 8 and 120 characters is required';
  end if;
  if not exists(select 1 from public.application_profiles p where p.user_id=v_user and p.automation_enabled=true and p.run_when_online=true) then
    raise insufficient_privilege using message='Browser automation is not enabled for this profile';
  end if;
  for v_org in select distinct om.organization_id from public.organization_members om where om.user_id=v_user loop
    insert into public.automation_jobs(organization_id,created_by,job_type,title,instructions,input_refs,output,status,priority,requires_human_approval,idempotency_key,task_family,source_opportunity_id)
    select a.organization_id,v_user,'application_draft',left('Browser application execution: '||a.role_title,240),
      'Use only the verified official application route. Complete supported truthful fields and attach the exact tailored CV and linked supporting documents. Never bypass CAPTCHA, MFA, consent, legal declarations, signatures, fees or other human checkpoints. Never retry an uncertain submission.',
      jsonb_build_array(jsonb_build_object('entity_type','job_application','entity_id',a.id::text)),
      jsonb_build_object('execution_state','queued','submission_allowed',false),'queued',70,true,
      'application-execution:'||a.id::text,'application_submission',a.source_opportunity_id
    from public.job_applications a
    where a.organization_id=v_org and a.created_by=v_user and a.status='Ready for review'
      and a.application_route='Permitted browser workflow' and a.submission_route_verified=true
      and a.verified_submission_url is not null and a.cv_document_id is not null
      and a.tailored_cv_draft is not null and a.execution_state in ('not_queued','queued','ready')
    on conflict(organization_id,idempotency_key) do nothing;
  end loop;
  return query
  with candidates as (
    select j.id from public.automation_jobs j
    join lateral (select (x->>'entity_id')::uuid application_id from jsonb_array_elements(j.input_refs) x
      where x->>'entity_type'='job_application' limit 1) ref on true
    join public.job_applications a on a.id=ref.application_id and a.organization_id=j.organization_id and a.created_by=v_user
    join public.application_profiles p on p.user_id=v_user
    where j.organization_id in(select organization_id from public.organization_members where user_id=v_user)
      and j.task_family='application_submission' and j.available_at<=now() and j.attempts<j.max_attempts
      and a.status='Ready for review' and a.submission_route_verified=true and a.verified_submission_url is not null
      and p.automation_enabled=true and p.run_when_online=true
      and (j.status='queued' or (j.status='running' and j.locked_at<now()-interval '10 minutes'
        and coalesce(j.output->>'execution_state','') not in ('submitting','submission_unknown')))
      and coalesce(j.output->>'execution_state','') not in ('submitting','submission_unknown')
    order by j.priority desc,j.created_at asc for update of j skip locked limit v_limit
  ), claimed as (
    update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,
      started_at=coalesce(j.started_at,now()),updated_at=now(),
      output=coalesce(j.output,'{}'::jsonb)||jsonb_build_object('execution_state','claimed','claimed_by_user',v_user,'claimed_by_worker',p_worker_id,'claimed_at',now())
    from candidates c where j.id=c.id returning j.*
  ), app_state as (
    update public.job_applications a set execution_state='claimed',execution_last_error=null,updated_at=now()
    from claimed j cross join lateral jsonb_array_elements(j.input_refs) x
    where x->>'entity_type'='job_application' and a.id=(x->>'entity_id')::uuid and a.created_by=v_user returning a.id
  ) select c.* from claimed c;
end;
$function$;
revoke all on function public.velora_claim_browser_application_tasks(text,integer) from public,anon;
grant execute on function public.velora_claim_browser_application_tasks(text,integer) to authenticated;

create or replace function public.velora_heartbeat_browser_application_task(p_job_id uuid,p_worker_id text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_count integer;
begin
  if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
  update public.automation_jobs j set locked_at=now(),updated_at=now()
  where j.id=p_job_id and j.task_family='application_submission' and j.status='running' and j.locked_by=p_worker_id
    and j.organization_id in(select organization_id from public.organization_members where user_id=v_user);
  get diagnostics v_count=row_count;
  if v_count=0 then raise insufficient_privilege using message='Active task lease not found'; end if;
  return jsonb_build_object('ok',true,'lease_refreshed_at',now());
end;
$function$;
revoke all on function public.velora_heartbeat_browser_application_task(uuid,text) from public,anon;
grant execute on function public.velora_heartbeat_browser_application_task(uuid,text) to authenticated;

create or replace function public.velora_report_browser_application_task(p_job_id uuid,p_worker_id text,p_report jsonb,p_outcome text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_job public.automation_jobs%rowtype; v_app_id uuid; v_app public.job_applications%rowtype; v_now timestamptz:=now();
begin
  if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
  if p_outcome not in ('filled','blocked','submission_unknown','receipt_detected') then
    raise invalid_parameter_value using message='Unsupported execution outcome';
  end if;
  select * into v_job from public.automation_jobs where id=p_job_id and task_family='application_submission'
    and status='running' and locked_by=p_worker_id
    and organization_id in(select organization_id from public.organization_members where user_id=v_user) for update;
  if not found then raise insufficient_privilege using message='Active task lease not found for this user and worker'; end if;
  select (x->>'entity_id')::uuid into v_app_id from jsonb_array_elements(v_job.input_refs) x where x->>'entity_type'='job_application' limit 1;
  select * into v_app from public.job_applications where id=v_app_id and organization_id=v_job.organization_id and created_by=v_user for update;
  if not found then raise insufficient_privilege using message='Application not found or not owned by this user'; end if;
  if p_outcome='filled' then
    update public.automation_jobs set status='completed',completed_at=v_now,locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','filled_waiting_review','last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='filled_waiting_review',execution_last_report=coalesce(p_report,'{}'::jsonb),execution_last_error=null,updated_at=v_now where id=v_app_id;
  elsif p_outcome='blocked' then
    update public.automation_jobs set status='waiting_human',locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','human_checkpoint','last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='human_checkpoint',execution_last_report=coalesce(p_report,'{}'::jsonb),updated_at=v_now where id=v_app_id;
  elsif p_outcome='submission_unknown' then
    update public.automation_jobs set status='waiting_human',locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','submission_unknown','automatic_retry_blocked',true,'last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='submission_unknown',execution_last_report=coalesce(p_report,'{}'::jsonb),
      execution_last_error='Submission outcome is uncertain; automatic retry blocked.',updated_at=v_now where id=v_app_id;
  else
    if coalesce(p_report->>'confirmation_reference','')='' and coalesce(p_report->>'confirmation_url','') !~* '^https://' then
      raise invalid_parameter_value using message='A receipt reference or HTTPS confirmation URL is required';
    end if;
    update public.automation_jobs set status='completed',completed_at=v_now,locked_at=null,locked_by=null,
      output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state','receipt_detected','receipt',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),updated_at=v_now where id=p_job_id;
    update public.job_applications set execution_state='receipt_detected',submission_reference=nullif(p_report->>'confirmation_reference',''),
      submission_evidence_url=nullif(p_report->>'confirmation_url',''),execution_last_report=coalesce(p_report,'{}'::jsonb),updated_at=v_now where id=v_app_id;
  end if;
  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  values(v_job.organization_id,p_job_id,v_user,'browser_agent_'||p_outcome,'Browser agent reported execution outcome',
    jsonb_build_object('application_id',v_app_id,'report',coalesce(p_report,'{}'::jsonb)));
  return jsonb_build_object('ok',true,'job_id',p_job_id,'application_id',v_app_id,'execution_state',p_outcome,
    'automatic_retry_blocked',p_outcome='submission_unknown');
end;
$function$;
revoke all on function public.velora_report_browser_application_task(uuid,text,jsonb,text) from public,anon;
grant execute on function public.velora_report_browser_application_task(uuid,text,jsonb,text) to authenticated;


-- Keep browser application jobs out of the general-purpose worker. They have a separate
-- browser-session lease and must not be consumed by the background task worker.
create or replace function private.claim_automation_jobs(p_worker_id text,p_limit integer default 1,p_lease_seconds integer default 300)
returns setof public.automation_jobs language plpgsql security definer set search_path=''
as $function$
declare v_limit integer:=least(greatest(coalesce(p_limit,1),1),10); v_lease_seconds integer:=least(greatest(coalesce(p_lease_seconds,300),30),1800);
begin
 if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise exception 'A worker identifier between 8 and 120 characters is required'; end if;
 return query
 with candidates as (
  select j.id from public.automation_jobs j where j.available_at<=now() and j.attempts<j.max_attempts
   and coalesce(j.task_family,'')<>'application_submission'
   and (not j.requires_human_approval or j.approved_at is not null)
   and (j.status='queued' or (j.status='running' and (j.locked_at is null or j.locked_at<now()-make_interval(secs=>v_lease_seconds))))
  order by j.priority desc,j.created_at asc for update skip locked limit v_limit
 ), claimed as (
  update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,
   started_at=coalesce(j.started_at,now()),updated_at=now() from candidates c where j.id=c.id returning j.*
 ), logged as (
  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  select c.organization_id,c.id,null,'claimed','Job claimed by trusted worker',jsonb_build_object('worker_id',p_worker_id,'attempt',c.attempts)
  from claimed c returning job_id
 ) select c.* from claimed c join logged l on l.job_id=c.id;
end;
$function$;

create or replace function private.claim_automation_jobs(p_organization_id uuid,p_worker_id text,p_limit integer default 1,p_lease_seconds integer default 300)
returns setof public.automation_jobs language plpgsql security definer set search_path=''
as $function$
declare v_limit integer:=least(greatest(coalesce(p_limit,1),1),10); v_lease_seconds integer:=least(greatest(coalesce(p_lease_seconds,300),30),1800);
begin
 if p_organization_id is null then raise exception 'Organization is required'; end if;
 if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise exception 'A worker identifier between 8 and 120 characters is required'; end if;
 return query
 with candidates as (
  select j.id from public.automation_jobs j where j.organization_id=p_organization_id and j.available_at<=now()
   and j.attempts<j.max_attempts and coalesce(j.task_family,'')<>'application_submission'
   and (not j.requires_human_approval or j.approved_at is not null)
   and (j.status='queued' or (j.status='running' and (j.locked_at is null or j.locked_at<now()-make_interval(secs=>v_lease_seconds))))
  order by j.priority desc,j.created_at asc for update skip locked limit v_limit
 ), claimed as (
  update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,
   started_at=coalesce(j.started_at,now()),updated_at=now() from candidates c where j.id=c.id returning j.*
 ), logged as (
  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  select c.organization_id,c.id,null,'claimed','Job claimed by trusted worker',jsonb_build_object('worker_id',p_worker_id,'attempt',c.attempts)
  from claimed c returning job_id
 ) select c.* from claimed c join logged l on l.job_id=c.id;
end;
$function$;
