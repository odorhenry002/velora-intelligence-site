-- Shared normalized submission cases for jobs, grants, tenders, freelance and supplier applications.
create table if not exists public.velora_submission_cases (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, created_by uuid not null,
 application_type text not null check(application_type in ('job','grant','tender','freelance','supplier')),
 source_table text not null, source_record_id uuid not null, opportunity_id uuid, title text not null,
 counterparty text, country text, source_url text, deadline_at timestamptz, narrative text, cover_letter text,
 requested_amount numeric, currency_code text, source_status text,
 status text not null default 'draft' check(status in ('draft','ready_for_review','queued','claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted','withdrawn')),
 verified_submission_url text, submission_route_verified boolean not null default false, route_verified_at timestamptz,
 portal_provider text not null default 'generic', portal_adapter_version text, adapter_verified boolean not null default false,
 adapter_verified_at timestamptz, adapter_verification_evidence jsonb not null default '{}'::jsonb,
 supporting_document_ids uuid[] not null default '{}', screening_answers jsonb not null default '[]'::jsonb,
 execution_job_id uuid, execution_report jsonb not null default '{}'::jsonb, execution_error text,
 submitted_at timestamptz, submission_reference text, submission_evidence_url text,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(organization_id,application_type,source_table,source_record_id),
 constraint velora_submission_cases_https_route check(verified_submission_url is null or verified_submission_url ~* '^https://')
);
create index if not exists velora_submission_cases_queue_idx on public.velora_submission_cases(organization_id,created_by,application_type,status,updated_at);
alter table public.velora_submission_cases enable row level security;
drop policy if exists velora_submission_cases_select_own on public.velora_submission_cases;
create policy velora_submission_cases_select_own on public.velora_submission_cases for select to authenticated using(created_by=auth.uid() and exists(select 1 from public.organization_members om where om.organization_id=velora_submission_cases.organization_id and om.user_id=auth.uid()));
drop policy if exists velora_submission_cases_insert_own on public.velora_submission_cases;
create policy velora_submission_cases_insert_own on public.velora_submission_cases for insert to authenticated with check(created_by=auth.uid() and exists(select 1 from public.organization_members om where om.organization_id=velora_submission_cases.organization_id and om.user_id=auth.uid()));
drop policy if exists velora_submission_cases_update_own on public.velora_submission_cases;
create policy velora_submission_cases_update_own on public.velora_submission_cases for update to authenticated using(created_by=auth.uid() and exists(select 1 from public.organization_members om where om.organization_id=velora_submission_cases.organization_id and om.user_id=auth.uid())) with check(created_by=auth.uid() and exists(select 1 from public.organization_members om where om.organization_id=velora_submission_cases.organization_id and om.user_id=auth.uid()));
grant select,insert,update on public.velora_submission_cases to authenticated;

create or replace function public.velora_sync_submission_cases() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_jobs integer:=0;
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 insert into public.velora_submission_cases(organization_id,created_by,application_type,source_table,source_record_id,opportunity_id,title,counterparty,country,source_url,deadline_at,narrative,cover_letter,source_status,status,supporting_document_ids,updated_at)
 select a.organization_id,v_user,'job','job_applications',a.id,a.opportunity_id,a.role_title,a.organisation,a.country,a.source_url,a.deadline::timestamptz,a.application_draft,a.cover_letter_draft,a.status,
 case when a.status='Ready for review' and a.tailored_cv_draft is not null then 'ready_for_review' else 'draft' end,a.supporting_document_ids,now()
 from public.job_applications a where a.created_by=v_user
 on conflict(organization_id,application_type,source_table,source_record_id) do update set title=excluded.title,counterparty=excluded.counterparty,source_url=excluded.source_url,narrative=coalesce(excluded.narrative,velora_submission_cases.narrative),cover_letter=coalesce(excluded.cover_letter,velora_submission_cases.cover_letter),source_status=excluded.source_status,status=case when velora_submission_cases.status in ('claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted') then velora_submission_cases.status else excluded.status end,updated_at=now();
 get diagnostics v_jobs=row_count;
 insert into public.velora_submission_cases(organization_id,created_by,application_type,source_table,source_record_id,opportunity_id,title,counterparty,source_url,deadline_at,narrative,cover_letter,requested_amount,currency_code,source_status,status,updated_at)
 select f.organization_id,v_user,'grant','global_funding_applications',f.id,f.opportunity_id,coalesce(f.application_title,f.project_title,'Funding application'),f.applicant_legal_name,null,f.deadline_at,concat_ws(E'\n\n',f.project_title,f.project_summary,f.application_narrative,f.budget_notes,f.co_funding_plan,f.risk_and_exclusion_notes),f.cover_letter_draft,f.requested_amount,f.currency_code,f.application_status,case when f.application_status ilike '%ready%' and f.application_narrative is not null then 'ready_for_review' else 'draft' end,now()
 from public.global_funding_applications f where f.user_id=v_user
 on conflict(organization_id,application_type,source_table,source_record_id) do update set title=excluded.title,narrative=coalesce(excluded.narrative,velora_submission_cases.narrative),cover_letter=coalesce(excluded.cover_letter,velora_submission_cases.cover_letter),requested_amount=excluded.requested_amount,currency_code=excluded.currency_code,source_status=excluded.source_status,status=case when velora_submission_cases.status in ('claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted') then velora_submission_cases.status else excluded.status end,updated_at=now();
 insert into public.velora_submission_cases(organization_id,created_by,application_type,source_table,source_record_id,opportunity_id,title,counterparty,country,source_url,deadline_at,narrative,source_status,status,updated_at)
 select c.organization_id,v_user,'tender','commercial_applications',c.id,c.opportunity_id,c.opportunity_title,c.buyer_name,c.country,c.source_url,c.deadline_at,c.application_draft,c.status,case when c.application_draft is not null and length(trim(c.application_draft))>80 then 'ready_for_review' else 'draft' end,now()
 from public.commercial_applications c where c.created_by=v_user and (c.opportunity_type ilike '%tender%' or c.opportunity_type ilike '%procurement%' or c.opportunity_type ilike '%rfp%' or c.opportunity_type ilike '%bid%')
 on conflict(organization_id,application_type,source_table,source_record_id) do update set title=excluded.title,counterparty=excluded.counterparty,country=excluded.country,source_url=excluded.source_url,deadline_at=excluded.deadline_at,narrative=coalesce(excluded.narrative,velora_submission_cases.narrative),source_status=excluded.source_status,status=case when velora_submission_cases.status in ('claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted') then velora_submission_cases.status else excluded.status end,updated_at=now();
 insert into public.velora_submission_cases(organization_id,created_by,application_type,source_table,source_record_id,title,counterparty,country,source_url,deadline_at,narrative,source_status,status,updated_at)
 select s.organization_id,v_user,'freelance','sector_opportunities',s.id,s.title,s.buyer_or_counterparty,s.country,s.source_url,s.deadline_at,s.description,s.status,'draft',now()
 from public.sector_opportunities s where s.created_by=v_user and (coalesce(s.opportunity_category,'') ilike '%freelance%' or coalesce(s.engagement_type,'') ilike '%freelance%' or coalesce(s.work_arrangement,'') ilike '%contract%' or coalesce(s.opportunity_type,'') ilike '%freelance%' or coalesce(s.opportunity_type,'') ilike '%contract%')
 on conflict(organization_id,application_type,source_table,source_record_id) do update set title=excluded.title,counterparty=excluded.counterparty,country=excluded.country,source_url=excluded.source_url,deadline_at=excluded.deadline_at,narrative=coalesce(excluded.narrative,velora_submission_cases.narrative),source_status=excluded.source_status,status=case when velora_submission_cases.status in ('claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted') then velora_submission_cases.status else 'draft' end,updated_at=now();
 insert into public.velora_submission_cases(organization_id,created_by,application_type,source_table,source_record_id,title,counterparty,country,source_url,narrative,source_status,status,updated_at)
 select s.organization_id,v_user,'supplier','supplier_sourcing_leads',s.id,s.supplier_name,s.supplier_name,s.country,coalesce(s.website_url,s.source_url),concat_ws(E'\n\n',s.evidence_summary,s.match_reason),s.outreach_status,'draft',now()
 from public.supplier_sourcing_leads s where s.created_by=v_user
 on conflict(organization_id,application_type,source_table,source_record_id) do update set title=excluded.title,counterparty=excluded.counterparty,country=excluded.country,source_url=excluded.source_url,narrative=coalesce(excluded.narrative,velora_submission_cases.narrative),source_status=excluded.source_status,status=case when velora_submission_cases.status in ('claimed','filled_waiting_review','human_checkpoint','submission_unknown','receipt_detected','submitted') then velora_submission_cases.status else 'draft' end,updated_at=now();
 return jsonb_build_object('ok',true,'synced_job_rows',v_jobs);
end;$$;
revoke all on function public.velora_sync_submission_cases() from public,anon;
grant execute on function public.velora_sync_submission_cases() to authenticated;

create or replace function public.velora_claim_submission_tasks(p_worker_id text,p_limit integer default 1) returns setof public.automation_jobs language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_org uuid; v_limit integer:=least(greatest(coalesce(p_limit,1),1),3);
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise invalid_parameter_value using message='Valid worker ID required'; end if;
 if not exists(select 1 from public.application_profiles p where p.user_id=v_user and p.automation_enabled=true and p.run_when_online=true) then raise insufficient_privilege using message='Browser automation is disabled'; end if;
 perform public.velora_sync_submission_cases(); perform public.velora_sync_submission_case_documents();
 for v_org in select distinct organization_id from public.organization_members where user_id=v_user loop
  insert into public.automation_jobs(organization_id,created_by,job_type,title,instructions,input_refs,output,status,priority,requires_human_approval,idempotency_key,task_family)
  select c.organization_id,v_user,'submission_execution',left('Submission execution: '||c.application_type||' — '||c.title,240),'Use only verified official HTTPS routes. Fill truthful supported fields and attach only linked documents. Never bypass human checkpoints or retry uncertain submissions.',jsonb_build_array(jsonb_build_object('entity_type','submission_case','entity_id',c.id::text)),jsonb_build_object('execution_state','queued','submission_allowed',false,'application_type',c.application_type),'queued',65,true,'submission-execution:'||c.id::text,'submission_execution'
  from public.velora_submission_cases c where c.organization_id=v_org and c.created_by=v_user and c.status='ready_for_review' and c.submission_route_verified=true and c.verified_submission_url is not null and c.execution_job_id is null
  on conflict(organization_id,idempotency_key) do nothing;
 end loop;
 return query with candidates as (
  select j.id from public.automation_jobs j join lateral(select (x->>'entity_id')::uuid case_id from jsonb_array_elements(j.input_refs) x where x->>'entity_type'='submission_case' limit 1) ref on true
  join public.velora_submission_cases c on c.id=ref.case_id and c.organization_id=j.organization_id and c.created_by=v_user
  where j.task_family='submission_execution' and j.organization_id in(select organization_id from public.organization_members where user_id=v_user) and j.available_at<=now() and j.attempts<j.max_attempts and c.status in ('queued','ready_for_review') and j.status='queued' and coalesce(j.output->>'execution_state','') not in ('submitting','submission_unknown')
  order by j.priority desc,j.created_at for update of j skip locked limit v_limit
 ), claimed as (
  update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,started_at=coalesce(j.started_at,now()),updated_at=now(),output=coalesce(j.output,'{}'::jsonb)||jsonb_build_object('execution_state','claimed','claimed_by_user',v_user,'claimed_by_worker',p_worker_id,'claimed_at',now()) from candidates x where j.id=x.id returning j.*
 ), mark_cases as (
  update public.velora_submission_cases c set status='claimed',execution_job_id=j.id,updated_at=now() from claimed j cross join lateral jsonb_array_elements(j.input_refs) x where x->>'entity_type'='submission_case' and c.id=(x->>'entity_id')::uuid returning c.id
 ) select * from claimed;
end;$$;
revoke all on function public.velora_claim_submission_tasks(text,integer) from public,anon;
grant execute on function public.velora_claim_submission_tasks(text,integer) to authenticated;

create or replace function public.velora_report_submission_task(p_job_id uuid,p_worker_id text,p_outcome text,p_report jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_job public.automation_jobs%rowtype; v_case public.velora_submission_cases%rowtype; v_case_id uuid; v_now timestamptz:=now();
begin
 if v_user is null then raise insufficient_privilege using message='Sign-in required'; end if;
 if p_outcome not in ('filled','blocked','submission_unknown','receipt_detected') then raise invalid_parameter_value using message='Unsupported outcome'; end if;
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

create or replace function private.claim_automation_jobs(p_worker_id text,p_limit integer default 1,p_lease_seconds integer default 300) returns setof public.automation_jobs language plpgsql security definer set search_path='' as $$
declare v_limit integer:=least(greatest(coalesce(p_limit,1),1),10);v_lease integer:=least(greatest(coalesce(p_lease_seconds,300),30),1800);
begin
 if p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise exception 'Valid worker identifier required'; end if;
 return query with candidates as(select j.id from public.automation_jobs j where j.available_at<=now() and j.attempts<j.max_attempts and coalesce(j.task_family,'') not in ('application_submission','submission_execution') and (not j.requires_human_approval or j.approved_at is not null) and (j.status='queued' or (j.status='running' and (j.locked_at is null or j.locked_at<now()-make_interval(secs=>v_lease))) ) order by j.priority desc,j.created_at for update skip locked limit v_limit),claimed as(update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,started_at=coalesce(j.started_at,now()),updated_at=now() from candidates c where j.id=c.id returning j.*),logged as(insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details) select c.organization_id,c.id,null,'claimed','Job claimed by trusted worker',jsonb_build_object('worker_id',p_worker_id,'attempt',c.attempts) from claimed c returning job_id) select c.* from claimed c join logged l on l.job_id=c.id;
end;$$;
create or replace function private.claim_automation_jobs(p_organization_id uuid,p_worker_id text,p_limit integer default 1,p_lease_seconds integer default 300) returns setof public.automation_jobs language plpgsql security definer set search_path='' as $$
declare v_limit integer:=least(greatest(coalesce(p_limit,1),1),10);v_lease integer:=least(greatest(coalesce(p_lease_seconds,300),30),1800);
begin
 if p_organization_id is null or p_worker_id is null or length(trim(p_worker_id))<8 or length(p_worker_id)>120 then raise exception 'Organization and valid worker identifier required'; end if;
 return query with candidates as(select j.id from public.automation_jobs j where j.organization_id=p_organization_id and j.available_at<=now() and j.attempts<j.max_attempts and coalesce(j.task_family,'') not in ('application_submission','submission_execution') and (not j.requires_human_approval or j.approved_at is not null) and (j.status='queued' or (j.status='running' and (j.locked_at is null or j.locked_at<now()-make_interval(secs=>v_lease))) ) order by j.priority desc,j.created_at for update skip locked limit v_limit),claimed as(update public.automation_jobs j set status='running',attempts=j.attempts+1,locked_at=now(),locked_by=p_worker_id,started_at=coalesce(j.started_at,now()),updated_at=now() from candidates c where j.id=c.id returning j.*),logged as(insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details) select c.organization_id,c.id,null,'claimed','Job claimed by trusted worker',jsonb_build_object('worker_id',p_worker_id,'attempt',c.attempts) from claimed c returning job_id) select c.* from claimed c join logged l on l.job_id=c.id;
end;$$;
