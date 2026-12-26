-- Application execution tasks must pass through the existing owner/admin approval flow.
update public.automation_jobs
set status = 'waiting_human',
    locked_at = null,
    locked_by = null,
    approval_reason = coalesce(approval_reason, 'Owner approval is required before application execution.'),
    output = coalesce(output, '{}'::jsonb) || jsonb_build_object('execution_state', 'awaiting_human_approval'),
    updated_at = now()
where task_family in ('application_submission', 'submission_execution')
  and requires_human_approval = true
  and approved_at is null
  and status in ('queued', 'running')
  and coalesce(output->>'execution_state', '') not in ('submitting', 'submission_unknown');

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
      jsonb_build_object('execution_state','awaiting_human_approval','submission_allowed',false),'waiting_human',70,true,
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
      and j.requires_human_approval is true and j.approved_by is not null and j.approved_at is not null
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

create or replace function public.velora_claim_submission_tasks(p_worker_id text,p_limit integer default 1)
returns setof public.automation_jobs language plpgsql security definer set search_path='' as $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_limit integer:=least(greatest(coalesce(p_limit,1),1),3);
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise invalid_parameter_value using message='Valid worker ID required'; end if;
 if not exists(select 1 from public.application_profiles p where p.user_id=v_user and p.automation_enabled=true and p.run_when_online=true) then raise insufficient_privilege using message='Browser automation is disabled'; end if;
 perform public.velora_sync_submission_cases(); perform public.velora_sync_submission_case_documents();
 for v_org in select distinct organization_id from public.organization_members where user_id=v_user loop
  insert into public.automation_jobs(organization_id,created_by,job_type,title,instructions,input_refs,output,status,priority,requires_human_approval,idempotency_key,task_family)
  select c.organization_id,v_user,'submission_execution',left('Submission execution: '||c.application_type||' — '||c.title,240),'Use only verified official HTTPS routes. Fill truthful supported fields and attach only linked documents. Never bypass human checkpoints or retry uncertain submissions.',jsonb_build_array(jsonb_build_object('entity_type','submission_case','entity_id',c.id::text)),jsonb_build_object('execution_state','awaiting_human_approval','submission_allowed',false,'application_type',c.application_type),'waiting_human',65,true,'submission-execution:'||c.id::text,'submission_execution'
  from public.velora_submission_cases c where c.organization_id=v_org and c.created_by=v_user and c.status='ready_for_review' and c.submission_route_verified=true and c.verified_submission_url is not null and c.execution_job_id is null
  on conflict(organization_id,idempotency_key) do nothing;
 end loop;
 return query with candidates as (
  select j.id from public.automation_jobs j join lateral(select (x->>'entity_id')::uuid case_id from jsonb_array_elements(j.input_refs) x where x->>'entity_type'='submission_case' limit 1) ref on true
  join public.velora_submission_cases c on c.id=ref.case_id and c.organization_id=j.organization_id and c.created_by=v_user
  where j.task_family='submission_execution' and j.organization_id in(select organization_id from public.organization_members where user_id=v_user)
    and j.available_at<=now() and j.attempts<j.max_attempts and c.status in ('queued','ready_for_review')
    and j.requires_human_approval is true and j.approved_by is not null and j.approved_at is not null
    and j.status='queued' and coalesce(j.output->>'execution_state','') not in ('submitting','submission_unknown')
  order by j.priority desc,j.created_at for update of j skip locked limit v_limit
 ), claimed as (
  update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,
    started_at=coalesce(j.started_at,now()),updated_at=now(),
    output=coalesce(j.output,'{}'::jsonb)||jsonb_build_object('execution_state','claimed','claimed_by_user',v_user,'claimed_by_worker',p_worker_id,'claimed_at',now())
  from candidates x where j.id=x.id returning j.*
 ), mark_cases as (
  update public.velora_submission_cases c set status='claimed',execution_job_id=j.id,updated_at=now()
  from claimed j cross join lateral jsonb_array_elements(j.input_refs) x
  where x->>'entity_type'='submission_case' and c.id=(x->>'entity_id')::uuid returning c.id
 ) select * from claimed;
end;
$function$;
revoke all on function public.velora_claim_submission_tasks(text,integer) from public,anon;
grant execute on function public.velora_claim_submission_tasks(text,integer) to authenticated;
