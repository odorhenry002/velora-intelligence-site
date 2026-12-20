alter table public.velora_submission_cases
 add column if not exists cv_document_id uuid,
 add column if not exists opportunity_category text,
 add column if not exists source_evidence jsonb not null default '{}'::jsonb;
create index if not exists velora_submission_cases_cv_idx on public.velora_submission_cases(cv_document_id) where cv_document_id is not null;

create or replace function public.velora_heartbeat_submission_task(p_job_id uuid,p_worker_id text)
returns jsonb language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_count integer;
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 update public.automation_jobs j set locked_at=now(),updated_at=now()
 where j.id=p_job_id and j.task_family='submission_execution' and j.status='running' and j.locked_by=p_worker_id
 and j.organization_id in(select organization_id from public.organization_members where user_id=v_user);
 get diagnostics v_count=row_count;
 if v_count=0 then raise insufficient_privilege using message='Active submission lease not found'; end if;
 return jsonb_build_object('ok',true,'lease_refreshed_at',now());
end;$function$;
revoke all on function public.velora_heartbeat_submission_task(uuid,text) from public,anon;
grant execute on function public.velora_heartbeat_submission_task(uuid,text) to authenticated;

create or replace function public.velora_sync_submission_case_documents()
returns integer language plpgsql security definer set search_path=''
as $function$
declare v_user uuid:=auth.uid(); v_count integer:=0;
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 update public.velora_submission_cases c set cv_document_id=a.cv_document_id, opportunity_category='job', updated_at=now()
 from public.job_applications a where c.created_by=v_user and c.source_table='job_applications' and c.source_record_id=a.id and a.created_by=v_user;
 get diagnostics v_count=row_count;
 update public.velora_submission_cases c set cv_document_id=f.cv_document_id, opportunity_category='grant', updated_at=now()
 from public.global_funding_applications f where c.created_by=v_user and c.source_table='global_funding_applications' and c.source_record_id=f.id and f.user_id=v_user;
 return v_count;
end;$function$;
revoke all on function public.velora_sync_submission_case_documents() from public,anon;
grant execute on function public.velora_sync_submission_case_documents() to authenticated;
