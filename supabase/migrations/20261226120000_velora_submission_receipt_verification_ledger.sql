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
