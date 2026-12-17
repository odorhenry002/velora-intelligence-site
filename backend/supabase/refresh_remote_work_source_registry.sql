-- Refresh registry metadata after the remote-work connector's successful
-- five-feed test on 17 December 2026. This does not create or certify job leads.
-- Keep each feed separately visible in the registry while the importer aggregates them.
update public.sector_source_registry
set enabled = true,
    health_status = 'healthy',
    last_checked_at = '2026-12-17T09:45:03.931Z'::timestamptz,
    last_success_at = '2026-12-17T09:45:03.931Z'::timestamptz,
    last_error = null,
    notes = replace(
      replace(
        notes,
        'Check original listing and Nigeria eligibility.',
        'Check the original listing for country-specific eligibility and work-authorisation rules.'
      ),
      'Check original listing and Nigeria eligibility',
      'Check the original listing for country-specific eligibility and work-authorisation rules'
    )
where id in (
  'e1250634-9fa1-4c25-95a4-66bdf229e40a',
  'eb07ee56-d8c8-4283-bf6b-db4341211187',
  'd6bb2732-d3ae-413e-a5ed-19e772b6d773',
  '67d08d9e-702a-4354-b001-59739cf6446c',
  'dc0ef8d5-f38f-471e-9e0c-e2bfc47e4174'
);

update public.sector_source_registry
set notes = replace(
  notes,
  'Nigerian eligibility must be verified per notice.',
  'Eligibility must be checked for the bidder’s country of registration on each notice.'
)
where source_name = 'USTDA trade leads public RSS feed';
