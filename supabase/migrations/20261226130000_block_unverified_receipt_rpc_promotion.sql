-- Fail closed: authenticated execution-report RPCs cannot promote worker claims to receipt_detected.
-- Human submission attestations remain on their separate owner-confirmation workflow.
create or replace function public.velora_report_browser_application_task(p_job_id uuid,p_worker_id text,p_report jsonb,p_outcome text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_job public.automation_jobs%rowtype; v_app_id uuid; v_app public.job_applications%rowtype; v_now timestamptz:=now();
begin
  if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
  if p_outcome not in ('filled','blocked','submission_unknown','receipt_detected') then
    raise invalid_parameter_value using message='Unsupported execution outcome';
  end if;
  if p_outcome='receipt_detected' then
    raise insufficient_privilege using message='Receipt candidates require the trusted independent verifier; this RPC cannot confirm portal receipt';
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

create or replace function public.velora_report_submission_task(p_job_id uuid,p_worker_id text,p_outcome text,p_report jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_job public.automation_jobs%rowtype; v_case public.velora_submission_cases%rowtype; v_case_id uuid; v_now timestamptz:=now();
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 if p_outcome not in ('filled','blocked','submission_unknown','receipt_detected') then raise invalid_parameter_value using message='Unsupported outcome'; end if;
 if p_outcome='receipt_detected' then raise insufficient_privilege using message='Receipt candidates require the trusted independent verifier; this RPC cannot confirm portal receipt'; end if;
 select * into v_job from public.automation_jobs j where j.id=p_job_id and j.task_family='submission_execution' and j.status='running' and j.locked_by=p_worker_id and j.organization_id in(select organization_id from public.organization_members where user_id=v_user) for update;
 if not found then raise insufficient_privilege using message='Active execution lease not found'; end if;
 select (x->>'entity_id')::uuid into v_case_id from jsonb_array_elements(v_job.input_refs) x where x->>'entity_type'='submission_case' limit 1;
 select * into v_case from public.velora_submission_cases c where c.id=v_case_id and c.organization_id=v_job.organization_id and c.created_by=v_user for update;
 if not found then raise insufficient_privilege using message='Submission case not found'; end if;
 if p_outcome='receipt_detected' and coalesce(p_report->>'confirmation_reference','')='' and coalesce(p_report->>'confirmation_url','') !~* '^https://' then raise invalid_parameter_value using message='Receipt reference or HTTPS confirmation URL required'; end if;
 update public.velora_submission_cases set status=case p_outcome when 'filled' then 'filled_waiting_review' when 'blocked' then 'human_checkpoint' when 'submission_unknown' then 'submission_unknown' else 'receipt_detected' end,execution_report=coalesce(p_report,'{}'::jsonb),execution_error=case when p_outcome='submission_unknown' then 'Uncertain submission outcome; automatic retry blocked.' else null end,submission_reference=case when p_outcome='receipt_detected' then nullif(p_report->>'confirmation_reference','') else submission_reference end,submission_evidence_url=case when p_outcome='receipt_detected' then nullif(p_report->>'confirmation_url','') else submission_evidence_url end,updated_at=v_now where id=v_case_id;
 update public.automation_jobs set status=case when p_outcome in ('filled','receipt_detected') then 'completed' else 'waiting_human' end,completed_at=case when p_outcome in ('filled','receipt_detected') then v_now else completed_at end,locked_at=null,locked_by=null,output=coalesce(output,'{}'::jsonb)||jsonb_build_object('execution_state',p_outcome,'automatic_retry_blocked',p_outcome='submission_unknown','last_report',coalesce(p_report,'{}'::jsonb),'reported_at',v_now),updated_at=v_now where id=p_job_id;
 insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details) values(v_job.organization_id,p_job_id,v_user,'submission_agent_'||p_outcome,'Submission agent reported an outcome',jsonb_build_object('case_id',v_case_id,'report',coalesce(p_report,'{}'::jsonb)));
 return jsonb_build_object('ok',true,'case_id',v_case_id,'application_type',v_case.application_type,'status',p_outcome,'automatic_retry_blocked',p_outcome='submission_unknown');
end;$$;
revoke all on function public.velora_report_submission_task(uuid,text,text,jsonb) from public,anon;
grant execute on function public.velora_report_submission_task(uuid,text,text,jsonb) to authenticated;

-- Rollback requires restoring the prior definitions from migrations
-- 20261220231500_durable_browser_execution_queue.sql and
-- 20261221005900_unified_submission_case_execution.sql.
