create or replace function public.velora_enqueue_opportunity_review_jobs()
returns integer
language plpgsql
set search_path to ''
as $function$
declare
  v_org_id uuid := 'fe577b61-ce5a-4a47-9663-32cf9a19b2d7'::uuid;
  v_owner_id uuid;
  v_inserted integer := 0;
begin
  select o.owner_id into v_owner_id
  from public.organizations o
  where o.id = v_org_id;

  if v_owner_id is null then
    raise exception 'Velora scheduler workspace owner was not found';
  end if;

  with candidates as (
    select
      so.id, so.sector, so.title, so.opportunity_type,
      so.buyer_or_counterparty, so.country, so.region, so.city,
      so.description, so.eligibility_summary, so.deadline_at,
      so.published_at, so.source_name, so.source_url,
      so.evidence_excerpt, so.evidence_captured_at, so.source_record_id,
      so.estimated_value, so.currency, so.source_verified, so.created_at
    from public.sector_opportunities so
    where so.organization_id = v_org_id
      and so.status = 'new'
      and (so.deadline_at is null or so.deadline_at >= now())
      and (so.deadline_at is not null or so.published_at >= now() - interval '45 days')
      and nullif(trim(so.source_url), '') is not null
      and nullif(trim(so.evidence_excerpt), '') is not null
      and not exists (
        select 1
        from public.automation_jobs aj
        where aj.organization_id = so.organization_id
          and aj.idempotency_key = 'opportunity-screen-v1:' || so.id::text
      )
    order by
      so.source_verified desc,
      so.deadline_at asc nulls last,
      so.published_at desc nulls last,
      so.created_at desc,
      so.id
    limit 5
  ),
  inserted as (
    insert into public.automation_jobs (
      organization_id, created_by, job_type, title, instructions,
      input_refs, output, status, priority, requires_human_approval,
      idempotency_key, attempts, max_attempts, available_at,
      sector, source_opportunity_id, task_family
    )
    select
      v_org_id, v_owner_id, 'opportunity_screen',
      left('Evidence triage: ' || c.title, 240),
      left(
        'Review this source record using only the supplied evidence. ' ||
        'Do not browse or infer missing facts. State exactly the supplied source_verified value (' ||
        c.source_verified::text || '); this indicates source provenance only, not current open status or eligibility. ' ||
        'Extract the opportunity type, buyer/counterparty, country, deadline, stated value and currency only when present. ' ||
        'Classify the record accurately as a personal work opportunity (employment/freelance), a business opportunity ' ||
        '(procurement/tender/buyer request/supplier offer/contract), a funding opportunity, statistical/background information, ' ||
        'a project notice, or an ambiguous lead. Personal employment and freelance opportunities are a separate first-class channel. ' ||
        'Never filter, rank, or exclude any opportunity based on the founder''s CV, education, language, experience, country, ' ||
        'or personal eligibility. Extract eligibility only when the source explicitly states it; otherwise mark it unknown. ' ||
        'Preserve every opportunity and its source URL. Identify source-evidence gaps, deadline/expiry risk, and the next verification ' ||
        'step without inventing facts. Never contact anyone, submit anything, or change the source record. Mark the output as a draft requiring human review.',
        4000
      ),
      jsonb_build_array(jsonb_build_object(
        'kind','sector_opportunity_source_record',
        'opportunity_id',c.id,'sector',c.sector,'title',c.title,
        'opportunity_type',c.opportunity_type,'buyer_or_counterparty',c.buyer_or_counterparty,
        'country',c.country,'region',c.region,'city',c.city,'description',c.description,
        'eligibility_summary',c.eligibility_summary,'deadline_at',c.deadline_at,
        'published_at',c.published_at,'source_name',c.source_name,'source_url',c.source_url,
        'evidence_excerpt',c.evidence_excerpt,'evidence_captured_at',c.evidence_captured_at,
        'source_record_id',c.source_record_id,'estimated_value',c.estimated_value,
        'currency',c.currency,'source_verified',c.source_verified,'created_at',c.created_at
      )),
      '{}'::jsonb,'queued',
      case when c.deadline_at is not null and c.deadline_at <= now() + interval '7 days' then 80 else 60 end,
      false,
      'opportunity-screen-v1:' || c.id::text,
      0,3,now(),c.sector,c.id,'source_opportunity_triage'
    from candidates c
    on conflict (organization_id,idempotency_key) do nothing
    returning id
  )
  select count(*)::integer into v_inserted from inserted;

  return v_inserted;
end;
$function$;
