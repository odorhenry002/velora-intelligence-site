create table if not exists public.founder_approval_queue (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  created_by uuid not null default auth.uid() references auth.users(id),
  action_type text not null check (action_type = any (array[
    'contract_review','contract_signature','rfq_approval','proposal_approval',
    'buyer_outreach','supplier_outreach','bid_submission','application_submission',
    'purchase_order','payment_release','fulfilment_release','other'
  ])),
  title text not null check (length(trim(title)) between 3 and 240),
  sector text,
  counterparty_name text,
  counterparty_contact text,
  description text,
  evidence_summary text,
  source_url text,
  document_url text,
  document_text text check (document_text is null or length(document_text) <= 100000),
  proposed_value numeric(18,2) check (proposed_value is null or proposed_value >= 0),
  currency_code text check (currency_code is null or currency_code ~ '^[A-Z]{3}$'),
  priority smallint not null default 3 check (priority between 1 and 5),
  due_at timestamptz,
  requires_signature boolean not null default false,
  status text not null default 'awaiting_review' check (status = any (array[
    'awaiting_review','approved','ready_for_signature','changes_requested',
    'rejected','signed','completed','cancelled'
  ])),
  reviewer_notes text,
  approved_by uuid references auth.users(id),
  approved_at timestamptz,
  signed_by uuid references auth.users(id),
  signed_at timestamptz,
  signed_document_url text,
  completed_at timestamptz,
  related_deal_id uuid references public.commercial_deals(id) on delete set null,
  related_supplier_quote_id uuid references public.supplier_quotes(id) on delete set null,
  related_sourcing_request_id uuid references public.supplier_sourcing_requests(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint founder_approval_source_url_https check (source_url is null or source_url ~* '^https://'),
  constraint founder_approval_document_url_https check (document_url is null or document_url ~* '^https://'),
  constraint founder_approval_signed_document_url_https check (signed_document_url is null or signed_document_url ~* '^https://'),
  constraint founder_approval_approved_status_requires_decision check (
    status not in ('approved','ready_for_signature','changes_requested','rejected')
    or (approved_by is not null and approved_at is not null)
  ),
  constraint founder_approval_signature_ready_requires_signature check (
    status <> 'ready_for_signature' or requires_signature = true
  ),
  constraint founder_approval_signed_status_requires_evidence check (
    status not in ('signed','completed') or not requires_signature
    or (signed_by is not null and signed_at is not null and signed_document_url is not null)
  )
);

create index if not exists founder_approval_queue_org_status_created_idx
  on public.founder_approval_queue (organization_id, status, created_at desc);
create index if not exists founder_approval_queue_org_due_idx
  on public.founder_approval_queue (organization_id, due_at)
  where status in ('awaiting_review','ready_for_signature','changes_requested');
create index if not exists founder_approval_queue_related_deal_idx
  on public.founder_approval_queue (related_deal_id)
  where related_deal_id is not null;

alter table public.founder_approval_queue enable row level security;

drop policy if exists founder_approval_queue_select_owner_admin on public.founder_approval_queue;
create policy founder_approval_queue_select_owner_admin
  on public.founder_approval_queue for select to authenticated
  using (private.is_org_member(organization_id, array['owner','admin']::text[]));

drop policy if exists founder_approval_queue_insert_owner_admin on public.founder_approval_queue;
create policy founder_approval_queue_insert_owner_admin
  on public.founder_approval_queue for insert to authenticated
  with check (
    private.is_org_member(organization_id, array['owner','admin']::text[])
    and created_by = (select auth.uid())
  );

drop policy if exists founder_approval_queue_update_owner_admin on public.founder_approval_queue;
create policy founder_approval_queue_update_owner_admin
  on public.founder_approval_queue for update to authenticated
  using (private.is_org_member(organization_id, array['owner','admin']::text[]))
  with check (private.is_org_member(organization_id, array['owner','admin']::text[]));

grant select, insert, update on public.founder_approval_queue to authenticated;
revoke all on public.founder_approval_queue from anon;

comment on table public.founder_approval_queue is
  'Tenant-scoped founder action queue for review, RFQ/proposal/outreach approval, contract signature tracking and fulfilment sign-off. Signature status requires a signed-document URL and timestamp; this table does not provide electronic signature execution.';
comment on column public.founder_approval_queue.status is
  'awaiting_review -> approved or ready_for_signature -> signed -> completed; changes_requested, rejected and cancelled are terminal until a new request is created.';
