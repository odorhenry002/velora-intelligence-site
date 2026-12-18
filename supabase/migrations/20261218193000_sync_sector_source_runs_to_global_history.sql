-- Centralize scheduled source-run observability.
-- Scheduled jobs have no human creator, so created_by must be nullable.
alter table public.global_discovery_run_history
  alter column created_by drop not null;

create or replace function public.sync_sector_source_run_to_global_history()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
declare
  normalized_status text;
  elapsed_ms integer;
begin
  normalized_status := case new.status
    when 'succeeded' then 'success'
    when 'partial' then 'partial'
    when 'failed' then 'failed'
    else null
  end;
  if normalized_status is null then return new; end if;

  elapsed_ms := case
    when new.started_at is not null and new.completed_at is not null
      then greatest(0, floor(extract(epoch from (new.completed_at - new.started_at)) * 1000)::integer)
    else null
  end;

  insert into public.global_discovery_run_history (
    id, organization_id, source_id, created_by, source_code, query_text,
    country_filter, run_status, result_count, duplicate_count, duration_ms,
    error_message, retrieved_at, created_at
  ) values (
    new.id, new.organization_id, null, new.created_by,
    coalesce(new.importer_key, new.source_name, 'unknown'),
    coalesce(new.source_name, new.importer_key, 'scheduled discovery'),
    null, normalized_status,
    greatest(coalesce(new.candidate_count, new.fetched_count, 0), 0),
    greatest(coalesce(new.duplicate_count, 0), 0),
    elapsed_ms,
    nullif(new.error_summary, ''),
    coalesce(new.completed_at, new.started_at, new.created_at, now()),
    coalesce(new.created_at, now())
  )
  on conflict (id) do update set
    organization_id = excluded.organization_id,
    source_code = excluded.source_code,
    query_text = excluded.query_text,
    run_status = excluded.run_status,
    result_count = excluded.result_count,
    duplicate_count = excluded.duplicate_count,
    duration_ms = excluded.duration_ms,
    error_message = excluded.error_message,
    retrieved_at = excluded.retrieved_at;

  return new;
end;
$$;

drop trigger if exists sector_source_runs_sync_global_history on public.sector_source_runs;
create trigger sector_source_runs_sync_global_history
after insert or update on public.sector_source_runs
for each row execute function public.sync_sector_source_run_to_global_history();

insert into public.global_discovery_run_history (
  id, organization_id, source_id, created_by, source_code, query_text,
  country_filter, run_status, result_count, duplicate_count, duration_ms,
  error_message, retrieved_at, created_at
)
select
  r.id, r.organization_id, null, r.created_by,
  coalesce(r.importer_key, r.source_name, 'unknown'),
  coalesce(r.source_name, r.importer_key, 'scheduled discovery'),
  null,
  case r.status when 'succeeded' then 'success' when 'partial' then 'partial' when 'failed' then 'failed' end,
  greatest(coalesce(r.candidate_count, r.fetched_count, 0), 0),
  greatest(coalesce(r.duplicate_count, 0), 0),
  case when r.started_at is not null and r.completed_at is not null
    then greatest(0, floor(extract(epoch from (r.completed_at-r.started_at))*1000)::integer)
    else null end,
  nullif(r.error_summary, ''),
  coalesce(r.completed_at, r.started_at, r.created_at, now()),
  coalesce(r.created_at, now())
from public.sector_source_runs r
where r.status in ('succeeded','partial','failed')
on conflict (id) do update set
  organization_id=excluded.organization_id,
  source_code=excluded.source_code,
  query_text=excluded.query_text,
  run_status=excluded.run_status,
  result_count=excluded.result_count,
  duplicate_count=excluded.duplicate_count,
  duration_ms=excluded.duration_ms,
  error_message=excluded.error_message,
  retrieved_at=excluded.retrieved_at;
