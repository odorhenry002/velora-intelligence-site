-- Rollback for 20261220180000_worker_heartbeat_and_retry_jitter.sql.
-- Restores the prior exponential backoff behavior without jitter.
create or replace function private.finish_automation_job(
  p_job_id uuid,
  p_worker_id text,
  p_success boolean,
  p_result jsonb default '{}'::jsonb,
  p_error text default null
)
returns table(job_status text, attempt_count integer)
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_job public.automation_jobs%rowtype;
  v_event text;
  v_message text;
  v_quota_deferred boolean := (
    not coalesce(p_success, false)
    and (
      coalesce(p_error, '') ilike '%quota%'
      or coalesce(p_error, '') ilike '%resource_exhausted%'
      or coalesce(p_error, '') ilike '%generate_content_free_tier_requests%'
      or coalesce(p_error, '') ilike '%rate limit%'
      or coalesce(p_error, '') ilike '%http 429%'
    )
  );
begin
  if p_job_id is null or p_worker_id is null or length(trim(p_worker_id)) < 8 then
    raise exception 'Job ID and valid worker identifier are required';
  end if;
  update public.automation_jobs as j
  set status = case when p_success then 'completed' when v_quota_deferred then 'queued'
        when j.attempts < j.max_attempts then 'queued' else 'failed' end,
      attempts = case when v_quota_deferred then greatest(j.attempts - 1, 0) else j.attempts end,
      output = case when p_success then coalesce(p_result, '{}'::jsonb) else j.output end,
      last_error = case when p_success then null else left(coalesce(p_error, 'Worker reported an unspecified failure'), 4000) end,
      available_at = case when v_quota_deferred then now() + interval '6 hours'
        when not p_success and j.attempts < j.max_attempts
          then now() + make_interval(secs => least(3600, 30 * power(2, greatest(j.attempts - 1, 0))::integer))
        else j.available_at end,
      completed_at = case when p_success then now() when v_quota_deferred then null when j.attempts >= j.max_attempts then now() else null end,
      locked_at = null, locked_by = null, updated_at = now()
  where j.id = p_job_id and j.status = 'running' and j.locked_by = p_worker_id
  returning j.* into v_job;
  if not found then raise exception 'Job not found, not running, or not owned by this worker'; end if;
  v_event := case when p_success then 'completed' when v_quota_deferred then 'retried'
    when v_job.status = 'queued' then 'retried' else 'failed' end;
  v_message := case when p_success then 'Job completed by trusted worker'
    when v_quota_deferred then 'Job deferred for six hours because the AI provider quota/rate limit was reached; retry count was not consumed'
    when v_job.status = 'queued' then 'Job failed and was scheduled for retry'
    else 'Job failed after reaching its retry limit' end;
  insert into public.automation_job_events(organization_id,job_id,actor_id,event_type,message,details)
  values(v_job.organization_id,v_job.id,null,v_event,v_message,
    jsonb_build_object('worker_id',p_worker_id,'attempt',v_job.attempts,'quota_deferred',v_quota_deferred,
      'retry_after_hours',case when v_quota_deferred then 6 else null end,
      'error',case when p_success then null else left(coalesce(p_error,'unspecified'),1000) end));
  return query select v_job.status,v_job.attempts;
end;
$function$;

drop function if exists public.velora_worker_heartbeat_jobs(uuid[],text);
