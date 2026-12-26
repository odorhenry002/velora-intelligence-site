-- Receipt integrity boundary: human attestations are not independently verified receipts.
-- This table is intentionally service-role-only. A future verifier must validate portal evidence
-- before inserting an independently_verified row. No client/RPC may self-promote a receipt.
create table if not exists public.velora_submission_receipt_verifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  application_id uuid not null references public.job_applications(id) on delete cascade,
  verification_status text not null default 'candidate_pending_review'
    check (verification_status in ('candidate_pending_review','independently_verified','rejected')),
  evidence_url text,
  evidence_sha256 text,
  source_host text,
  verification_method text,
  verifier_reference text,
  verification_result jsonb not null default '{}'::jsonb,
  submitted_reference text,
  detected_at timestamptz not null default now(),
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint velora_receipt_https_evidence check (evidence_url is null or evidence_url ~ '^https://'),
  constraint velora_receipt_sha256_format check (evidence_sha256 is null or evidence_sha256 ~ '^[a-f0-9]{64}$'),
  constraint velora_receipt_verified_requires_evidence check (
    verification_status <> 'independently_verified'
    or (verified_at is not null and evidence_sha256 is not null and verification_method is not null and source_host is not null)
  )
);

create index if not exists velora_receipt_verifications_org_status_idx
  on public.velora_submission_receipt_verifications (organization_id, verification_status, detected_at desc);
create index if not exists velora_receipt_verifications_application_idx
  on public.velora_submission_receipt_verifications (application_id, detected_at desc);

alter table public.velora_submission_receipt_verifications enable row level security;
revoke all on public.velora_submission_receipt_verifications from public, anon, authenticated;
grant select, insert, update, delete on public.velora_submission_receipt_verifications to service_role;

comment on table public.velora_submission_receipt_verifications is
  'Server-side receipt verification ledger. Human attestations and worker-reported references remain separate; only a trusted server-side verifier may write independently_verified records.';
comment on column public.velora_submission_receipt_verifications.verification_result is
  'Structured verifier output; never store credentials, session cookies, or personal secrets here.';


-- Replace the legacy metric: a timestamp/reference/URL is only a user attestation or candidate.
-- Keep confirmed_submissions at zero until a separately reviewed, access-controlled verifier
-- can safely expose counts from the service-role-only verification ledger.
create or replace view public.velora_submission_operations_v
with (security_invoker = true)
as
select
  o.id as organization_id,
  (select count(*) from public.sector_opportunities so where so.organization_id = o.id) as discovered_opportunities,
  (select count(*) from public.sector_opportunities so where so.organization_id = o.id and so.source_verified is true) as verified_opportunities,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.tailored_cv_draft is not null and ja.application_draft is not null) as applications_prepared,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.status in ('Queued','Preparing','Screening')) as applications_queued,
  (select count(*) from public.job_applications ja where ja.organization_id = o.id and ja.status in ('Ready for review','Approval required')) as applications_awaiting_review,
  0::bigint as confirmed_submissions,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.action_type = 'email' and ar.status = 'executed' and ar.result->>'provider_status' = 'accepted') as provider_accepted_unconfirmed,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'send_uncertain') +
  (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status = 'unknown') as uncertain_submissions,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'send_uncertain') + (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status in ('unknown','awaiting_human')) as pending_reconciliation,
  (select count(*) from public.velora_action_requests ar where ar.organization_id = o.id and ar.status = 'failed') +
  (select count(*) from public.velora_portal_submission_attempts pa where pa.organization_id = o.id and pa.status = 'failed') as failed_submissions,
  (select count(*) from public.velora_portal_connectors pc where pc.organization_id = o.id) as connector_count,
  (select count(*) from public.velora_portal_connectors pc where pc.organization_id = o.id and pc.integration_enabled is true) as enabled_connectors,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'queued') as queue_queued,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'running') as queue_running,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'waiting_human') as queue_waiting_human,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'failed' and aj.attempts >= aj.max_attempts) as queue_dead_letter,
  (select count(*) from public.automation_jobs aj where aj.organization_id = o.id and aj.status = 'failed' and aj.attempts < aj.max_attempts) as queue_retryable,
  (select count(*) from public.commercial_applications ca where ca.organization_id = o.id and ca.status not in ('rejected','withdrawn','expired')) as active_commercial_applications,
  (select count(*) from public.commercial_contracts cc where cc.organization_id = o.id and cc.status in ('signed','mobilised','in_delivery','accepted','invoiced','part_paid','paid','closed') and cc.signed_document_url is not null and cc.owner_approved_by is not null) as signed_contracts,
  (select coalesce(sum(cc.amount_received),0) from public.commercial_contracts cc where cc.organization_id = o.id and cc.payment_evidence_url is not null and cc.received_at is not null) as reconciled_revenue
from public.organizations o;

grant select on public.velora_submission_operations_v to authenticated;
comment on view public.velora_submission_operations_v is
'Read-only operational metrics. confirmed_submissions remains zero until independently verified receipt evidence is safely exposed; human attestations and provider acceptance are not portal receipts.';
