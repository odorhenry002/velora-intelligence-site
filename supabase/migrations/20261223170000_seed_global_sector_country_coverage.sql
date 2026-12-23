-- Seed an explicit, auditable country × sector coverage matrix.
-- Every new pair starts as not_assessed. This is catalogue completeness, not proof
-- that a source, listing, or submission route exists in that country/sector.
insert into public.sector_country_coverage (
  organization_id, sector_key, country_code, coverage_status,
  discoverable_listing_types, source_count, verified_source_count,
  opportunity_count, limitations
)
select
  s.organization_id,
  s.sector_key,
  c.country_code,
  'not_assessed',
  '{}'::text[],
  0,
  0,
  0,
  'Seeded from the active country and sector catalogues; discovery and source verification are still required.'
from public.sector_catalog s
cross join public.velora_country_catalog c
where c.active = true
on conflict (organization_id, sector_key, country_code) do nothing;

-- Refresh counts only from records already present in the source registry and
-- opportunity catalogue. Do not promote coverage_status based on counts alone.
update public.sector_country_coverage coverage
set
  source_count = coalesce((
    select count(*)::integer
    from public.sector_source_registry source
    where source.organization_id = coverage.organization_id
      and (source.sector_key = coverage.sector_key or source.sector_key is null)
      and (source.country_code = coverage.country_code or source.country_code is null)
  ), 0),
  verified_source_count = coalesce((
    select count(*)::integer
    from public.sector_source_registry source
    where source.organization_id = coverage.organization_id
      and source.health_status = 'healthy'
      and source.enabled = true
      and (source.sector_key = coverage.sector_key or source.sector_key is null)
      and (source.country_code = coverage.country_code or source.country_code is null)
  ), 0),
  opportunity_count = coalesce((
    select count(*)::integer
    from public.sector_opportunities opportunity
    where opportunity.organization_id = coverage.organization_id
      and opportunity.sector = coverage.sector_key
      and opportunity.country_code = coverage.country_code
  ), 0),
  updated_at = now();
