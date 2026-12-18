-- Revenue-first company applications and contract lifecycle.
-- This is separate from job_applications, which stores individual/person-level applications.
create table if not exists public.commercial_applications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  opportunity_id uuid references public.sector_opportunities(id) on delete set null,
  created_by uuid not null default auth.uid() references auth.users(id),
  opportunity_title text not null check (length(trim(opportunity_title)) between 3 and 500),
  buyer_name text, country text, sector text, opportunity_type text, source_url text,
  deadline_at timestamptz, published_value numeric(18,2) check (published_value is null or published_value >= 0),
  currency_code text check (currency_code is null or currency_code ~ '^[A-Z]{3}$'),
  source_verified_at timestamptz, open_status_checked_at timestamptz,
  eligibility_status text not null default 'not_checked' check (eligibility_status in ('not_checked','eligible','ineligible','needs_partner','unknown')),
  eligibility_evidence jsonb not null default '{}'::jsonb, commercial_assessment jsonb not null default '{}'::jsonb,
  application_draft text, attachments jsonb not null default '[]'::jsonb,
  status text not null default 'discovered' check (status = any(array['discovered','screening','qualified','ineligible','draft_ready','awaiting_approval','approved_to_submit','submitted','shortlisted','clarification','awarded','contract_review','signature_pending','contracted','rejected','withdrawn','expired'])),
  approval_required boolean not null default true, approved_by uuid references auth.users(id), approved_at timestamptz,
  submitted_at timestamptz, submission_receipt_url text, submission_reference text, award_evidence_url text,
  contract_id uuid, rejection_reason text, next_action text, next_action_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint commercial_application_source_https check (source_url is null or source_url ~* '^https://'),
  constraint commercial_application_receipt_https check (submission_receipt_url is null or submission_receipt_url ~* '^https://'),
  constraint commercial_application_award_https check (award_evidence_url is null or award_evidence_url ~* '^https://'),
  constraint commercial_application_approval_evidence check (status not in ('approved_to_submit','submitted','shortlisted','clarification','awarded','contract_review','signature_pending','contracted') or (approved_by is not null and approved_at is not null)),
  constraint commercial_application_submission_evidence check (status not in ('submitted','shortlisted','clarification','awarded','contract_review','signature_pending','contracted') or (submitted_at is not null and (submission_receipt_url is not null or submission_reference is not null)))
);
create unique index if not exists commercial_applications_org_opportunity_unique on public.commercial_applications(organization_id, opportunity_id) where opportunity_id is not null;
create index if not exists commercial_applications_org_status_deadline_idx on public.commercial_applications(organization_id, status, deadline_at);
create index if not exists commercial_applications_org_next_action_idx on public.commercial_applications(organization_id, next_action_at) where next_action_at is not null;

create table if not exists public.commercial_contracts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  application_id uuid references public.commercial_applications(id) on delete set null,
  created_by uuid not null default auth.uid() references auth.users(id),
  counterparty_name text not null check (length(trim(counterparty_name)) between 2 and 300),
  contract_title text not null check (length(trim(contract_title)) between 3 and 500),
  contract_reference text, currency_code text not null check (currency_code ~ '^[A-Z]{3}$'),
  contract_value numeric(18,2) not null check (contract_value >= 0),
  expected_cost numeric(18,2) check (expected_cost is null or expected_cost >= 0),
  payment_terms text, scope_summary text, starts_at date, ends_at date,
  status text not null default 'review' check (status in ('review','approved_for_signature','signature_pending','signed','mobilised','in_delivery','accepted','invoiced','part_paid','paid','disputed','terminated','closed')),
  agreement_url text, signed_document_url text, signed_by uuid references auth.users(id), signed_at timestamptz,
  owner_approved_by uuid references auth.users(id), owner_approved_at timestamptz,
  buyer_acceptance_evidence_url text, payment_evidence_url text,
  amount_received numeric(18,2) not null default 0 check (amount_received >= 0), received_at timestamptz,
  notes text, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint commercial_contract_agreement_https check (agreement_url is null or agreement_url ~* '^https://'),
  constraint commercial_contract_signed_doc_https check (signed_document_url is null or signed_document_url ~* '^https://'),
  constraint commercial_contract_acceptance_https check (buyer_acceptance_evidence_url is null or buyer_acceptance_evidence_url ~* '^https://'),
  constraint commercial_contract_payment_https check (payment_evidence_url is null or payment_evidence_url ~* '^https://'),
  constraint commercial_contract_signed_evidence check (status not in ('signed','mobilised','in_delivery','accepted','invoiced','part_paid','paid','closed') or (signed_by is not null and signed_at is not null and signed_document_url is not null and owner_approved_by is not null and owner_approved_at is not null)),
  constraint commercial_contract_payment_evidence check (amount_received = 0 or (payment_evidence_url is not null and received_at is not null)),
  constraint commercial_contract_received_not_over_value check (amount_received <= contract_value)
);
create index if not exists commercial_contracts_org_status_idx on public.commercial_contracts(organization_id, status, created_at desc);
create index if not exists commercial_contracts_application_idx on public.commercial_contracts(application_id) where application_id is not null;

alter table public.commercial_applications enable row level security;
alter table public.commercial_contracts enable row level security;
drop policy if exists commercial_applications_select_owner_admin on public.commercial_applications;
create policy commercial_applications_select_owner_admin on public.commercial_applications for select to authenticated using (private.is_org_member(organization_id, array['owner','admin']::text[]));
drop policy if exists commercial_applications_insert_owner_admin on public.commercial_applications;
create policy commercial_applications_insert_owner_admin on public.commercial_applications for insert to authenticated with check (private.is_org_member(organization_id, array['owner','admin']::text[]) and created_by = (select auth.uid()));
drop policy if exists commercial_applications_update_owner_admin on public.commercial_applications;
create policy commercial_applications_update_owner_admin on public.commercial_applications for update to authenticated using (private.is_org_member(organization_id, array['owner','admin']::text[])) with check (private.is_org_member(organization_id, array['owner','admin']::text[]));
drop policy if exists commercial_contracts_select_owner_admin on public.commercial_contracts;
create policy commercial_contracts_select_owner_admin on public.commercial_contracts for select to authenticated using (private.is_org_member(organization_id, array['owner','admin']::text[]));
drop policy if exists commercial_contracts_insert_owner_admin on public.commercial_contracts;
create policy commercial_contracts_insert_owner_admin on public.commercial_contracts for insert to authenticated with check (private.is_org_member(organization_id, array['owner','admin']::text[]) and created_by = (select auth.uid()));
drop policy if exists commercial_contracts_update_owner_admin on public.commercial_contracts;
create policy commercial_contracts_update_owner_admin on public.commercial_contracts for update to authenticated using (private.is_org_member(organization_id, array['owner','admin']::text[])) with check (private.is_org_member(organization_id, array['owner','admin']::text[]));
grant select, insert, update on public.commercial_applications, public.commercial_contracts to authenticated;
revoke all on public.commercial_applications, public.commercial_contracts from anon;
comment on table public.commercial_applications is 'Company-level paid-work pipeline. Submission stages require recorded owner approval and a submission receipt/reference; distinct from individual job_applications.';
comment on table public.commercial_contracts is 'Company contract register. Signed and delivery stages require owner approval and signed-document evidence; payment is counted only with evidence and receipt timestamp. No automated signing is provided.';
