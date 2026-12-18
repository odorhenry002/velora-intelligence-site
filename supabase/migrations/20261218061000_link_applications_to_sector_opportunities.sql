-- Preserve legacy opportunities while linking applications to imported sector opportunities.
alter table public.job_applications
  add column if not exists source_opportunity_id uuid
  references public.sector_opportunities(id) on delete set null;

create index if not exists job_applications_source_opportunity_idx
  on public.job_applications(source_opportunity_id);

create unique index if not exists job_applications_org_source_opportunity_unique
  on public.job_applications(organization_id, source_opportunity_id)
  where source_opportunity_id is not null;

-- Backfill source links only when the original URL identifies one exact imported record.
update public.job_applications a
set source_opportunity_id = matched.id
from lateral (
  select s.id
  from public.sector_opportunities s
  where s.organization_id = a.organization_id
    and a.source_url is not null
    and s.source_url = a.source_url
  order by s.created_at desc
  limit 1
) matched
where a.source_opportunity_id is null;
