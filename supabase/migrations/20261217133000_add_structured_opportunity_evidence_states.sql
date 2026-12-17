-- Structured opportunity evidence states.
-- Feed discovery is never treated as proof of an active vacancy or legal eligibility.
alter table public.opportunities
  add column if not exists source_verification_status text not null default 'discovered_unverified',
  add column if not exists source_checked_at timestamptz,
  add column if not exists source_last_observed_at timestamptz,
  add column if not exists source_check_method text,
  add column if not exists source_verification_notes text,
  add column if not exists source_http_status integer,
  add column if not exists eligibility_status text not null default 'unknown',
  add column if not exists eligibility_country text,
  add column if not exists eligibility_checked_at timestamptz,
  add column if not exists eligibility_evidence text,
  add column if not exists deadline_status text not null default 'unknown',
  add column if not exists deadline_checked_at timestamptz,
  add column if not exists evidence_confidence numeric(4,3),
  add column if not exists evidence_metadata jsonb not null default '{}'::jsonb;

alter table public.opportunities
  add constraint opportunities_source_verification_status_check
    check (source_verification_status in (
      'discovered_unverified','source_check_required','source_verified_active',
      'source_verified_closed','source_unavailable','conflicting_evidence'
    )),
  add constraint opportunities_source_check_method_check
    check (source_check_method is null or source_check_method in (
      'public_feed','official_page','official_api','human_review','other'
    )),
  add constraint opportunities_source_http_status_check
    check (source_http_status is null or source_http_status between 100 and 599),
  add constraint opportunities_eligibility_status_check
    check (eligibility_status in (
      'unknown','eligible','restricted','conditional','not_assessed','conflicting_evidence'
    )),
  add constraint opportunities_deadline_status_check
    check (deadline_status in (
      'unknown','not_supplied','confirmed','expired','conflicting','not_applicable'
    )),
  add constraint opportunities_evidence_confidence_check
    check (evidence_confidence is null or (evidence_confidence >= 0 and evidence_confidence <= 1)),
  add constraint opportunities_evidence_metadata_object_check
    check (jsonb_typeof(evidence_metadata) = 'object');

create index if not exists opportunities_org_source_status_idx
  on public.opportunities (organization_id, source_verification_status, source_last_observed_at desc);
create index if not exists opportunities_org_eligibility_status_idx
  on public.opportunities (organization_id, eligibility_status);
