-- Global opportunity metadata extension (additive; preserves existing records and policies).
alter table public.opportunities
  add column if not exists sector text,
  add column if not exists opportunity_category text,
  add column if not exists original_source_name text,
  add column if not exists source_reference_id text,
  add column if not exists evidence_excerpt text,
  add column if not exists evidence_captured_at timestamptz,
  add column if not exists source_published_at timestamptz,
  add column if not exists submission_route text,
  add column if not exists submission_url text,
  add column if not exists eligibility_requirements text,
  add column if not exists qualification_requirements text,
  add column if not exists published_value numeric,
  add column if not exists published_currency char(3),
  add column if not exists partnership_commission_route text,
  add column if not exists current_status_verification text not null default 'unverified',
  add column if not exists current_status_checked_at timestamptz,
  add column if not exists verification_notes text,
  add column if not exists engagement_type text,
  add column if not exists work_arrangement text,
  add column if not exists eligible_countries text[] not null default '{}',
  add column if not exists compensation_min numeric,
  add column if not exists compensation_max numeric,
  add column if not exists compensation_currency char(3),
  add column if not exists payment_terms text,
  add column if not exists next_action text,
  add column if not exists next_action_at timestamptz;

alter table public.sector_opportunities
  add column if not exists opportunity_category text,
  add column if not exists original_source_name text,
  add column if not exists source_reference_id text,
  add column if not exists submission_route text,
  add column if not exists submission_url text,
  add column if not exists qualification_requirements text,
  add column if not exists published_value numeric,
  add column if not exists published_currency char(3),
  add column if not exists partnership_commission_route text,
  add column if not exists current_status_verification text not null default 'unverified',
  add column if not exists current_status_checked_at timestamptz,
  add column if not exists engagement_type text,
  add column if not exists work_arrangement text,
  add column if not exists eligible_countries text[] not null default '{}',
  add column if not exists compensation_min numeric,
  add column if not exists compensation_max numeric,
  add column if not exists compensation_currency char(3),
  add column if not exists payment_terms text;

create index if not exists opportunities_org_sector_category_idx
  on public.opportunities(organization_id, sector, opportunity_category);
create index if not exists opportunities_org_current_status_idx
  on public.opportunities(organization_id, current_status_verification);
create index if not exists sector_opportunities_org_category_idx
  on public.sector_opportunities(organization_id, opportunity_category);
create index if not exists sector_opportunities_org_current_status_idx
  on public.sector_opportunities(organization_id, current_status_verification);

comment on column public.opportunities.current_status_verification is
  'Current/open status verification, distinct from source provenance and applicant eligibility.';
comment on column public.opportunities.eligibility_status is
  'Applicant eligibility review; must not be inferred from source verification.';
comment on column public.opportunities.published_value is
  'Only a value explicitly published by the source; leave null if not stated.';
