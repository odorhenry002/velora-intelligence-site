-- Require provider-backed live payment evidence before a receipt can be marked verified.
-- Browser/owner-entered receipt attestations remain reported and are excluded from collected revenue.

-- Demote legacy, unallocated receipts that were manually marked verified without
-- a matching live Paystack server-to-server evidence record. Allocated receipts
-- are preserved for invoice-allocation review, but dashboards and customer portal
-- access now require provider evidence.
update public.global_revenue_ledger r
set status = 'reported',
    verified_at = null,
    verified_by = null,
    updated_at = now()
where r.entry_type = 'receipt'
  and r.status = 'verified'
  and not (
    (case when pg_catalog.pg_input_is_valid(r.evidence_notes, 'jsonb')
      then r.evidence_notes::jsonb else '{}'::jsonb end ->> 'provider') = 'Paystack'
    and (case when pg_catalog.pg_input_is_valid(r.evidence_notes, 'jsonb')
      then r.evidence_notes::jsonb else '{}'::jsonb end ->> 'paystack_domain') = 'live'
    and (case when pg_catalog.pg_input_is_valid(r.evidence_notes, 'jsonb')
      then r.evidence_notes::jsonb else '{}'::jsonb end ->> 'verification') in (
        'server_to_server_success',
        'owner_reconciliation_server_to_server_success'
    )
    and nullif((case when pg_catalog.pg_input_is_valid(r.evidence_notes, 'jsonb')
      then r.evidence_notes::jsonb else '{}'::jsonb end ->> 'transaction_id'), '') is not null
  )
  and not exists (
    select 1 from public.invoice_payment_allocations a
    where a.organization_id = r.organization_id and a.receipt_entry_id = r.id
  );

create or replace function public.guard_global_revenue_verification()
returns trigger
language plpgsql
set search_path = ''
as $function$
declare
  actor_role text := coalesce(
    nullif(current_setting('request.jwt.claim.role', true), ''),
    auth.role(),
    ''
  );
  provider_evidence jsonb;
begin
  if tg_op = 'UPDATE'
     and old.entry_type = 'receipt'
     and old.status = 'verified'
     and actor_role <> 'service_role' then
    raise exception 'Provider-confirmed receipts cannot be changed by authenticated clients; use a separate reversal or adjustment entry.';
  end if;

  if new.status = 'verified' and new.entry_type = 'receipt' then
    if actor_role <> 'service_role' then
      raise exception 'Receipt verification requires server-to-server provider confirmation.';
    end if;

    begin
      provider_evidence := nullif(new.evidence_notes, '')::jsonb;
    exception when others then
      raise exception 'Verified receipts require structured provider evidence.';
    end;

    if jsonb_typeof(provider_evidence) is distinct from 'object'
       or provider_evidence ->> 'provider' is distinct from 'Paystack'
       or provider_evidence ->> 'paystack_domain' is distinct from 'live'
       or coalesce(provider_evidence ->> 'verification', '') not in (
         'server_to_server_success',
         'owner_reconciliation_server_to_server_success'
       )
       or nullif(provider_evidence ->> 'transaction_id', '') is null then
      raise exception 'Verified receipts require a successful live Paystack server-to-server transaction.';
    end if;
  elsif new.status = 'verified' then
    if not private.is_org_member(new.organization_id, array['owner','admin']) then
      raise exception 'Only workspace owners or admins can verify non-receipt revenue evidence.';
    end if;
  end if;

  if tg_op = 'UPDATE' and old.status = 'verified' and new.status = 'verified' then
    new.verified_at := old.verified_at;
    new.verified_by := old.verified_by;
  elsif new.status = 'verified' then
    new.verified_at := coalesce(new.verified_at, now());
    if actor_role <> 'service_role' then
      new.verified_by := coalesce(auth.uid(), new.verified_by);
    end if;
  else
    new.verified_at := null;
    new.verified_by := null;
  end if;

  new.updated_at := now();
  return new;
end;
$function$;

comment on function public.guard_global_revenue_verification() is
  'Receipt verification is restricted to trusted service-role writes carrying live Paystack server-to-server transaction evidence. Owner attestations remain reported, not verified cash.';

-- Preserve the existing invoice/receipt locking and amount-allocation checks,
-- but require the receipt itself to have live Paystack server-to-server evidence.
create or replace function public.validate_invoice_payment_allocation()
returns trigger
language plpgsql
set search_path = ''
as $function$
declare
  inv public.global_revenue_ledger%rowtype;
  rec public.global_revenue_ledger%rowtype;
  inv_alloc numeric(18,2);
  rec_alloc numeric(18,2);
  provider_evidence jsonb;
begin
  perform 1 from public.global_revenue_ledger g
  where g.id in (new.invoice_entry_id,new.receipt_entry_id)
  order by g.id for update;

  select * into inv from public.global_revenue_ledger
  where id=new.invoice_entry_id and organization_id=new.organization_id;
  select * into rec from public.global_revenue_ledger
  where id=new.receipt_entry_id and organization_id=new.organization_id;

  if inv.id is null or inv.entry_type <> 'invoice' then
    raise exception 'Allocation target must be an invoice in this organisation';
  end if;
  if rec.id is null or rec.entry_type <> 'receipt' then
    raise exception 'Payment source must be a receipt in this organisation';
  end if;
  if inv.client_id is null or rec.client_id is null or inv.client_id <> rec.client_id then
    raise exception 'Invoice and receipt must belong to the same customer';
  end if;
  if inv.currency_code <> rec.currency_code then
    raise exception 'Invoice and receipt currencies must match';
  end if;
  if rec.status <> 'verified' or rec.verified_at is null then
    raise exception 'Only provider-confirmed receipts can be allocated';
  end if;

  provider_evidence := case
    when pg_catalog.pg_input_is_valid(rec.evidence_notes, 'jsonb')
      then rec.evidence_notes::jsonb
    else '{}'::jsonb
  end;
  if jsonb_typeof(provider_evidence) is distinct from 'object'
     or provider_evidence ->> 'provider' is distinct from 'Paystack'
     or provider_evidence ->> 'paystack_domain' is distinct from 'live'
     or coalesce(provider_evidence ->> 'verification', '') not in (
       'server_to_server_success',
       'owner_reconciliation_server_to_server_success'
     )
     or coalesce(provider_evidence ->> 'transaction_id', '') !~ '^[0-9]+
-- Customer portal users may see a receipt only when it is backed by live Paystack
-- server-to-server evidence. Workspace members retain their existing access.
drop policy if exists global_revenue_ledger_select_member on public.global_revenue_ledger;
create policy global_revenue_ledger_select_member
on public.global_revenue_ledger
for select
to authenticated
using (
  private.is_org_member(organization_id)
  or (
    entry_type = 'invoice'
    and status = 'issued'
    and client_id is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
  or (
    entry_type = 'receipt'
    and status = 'verified'
    and client_id is not null
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'provider') = 'Paystack'
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'paystack_domain') = 'live'
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'verification') in (
        'server_to_server_success',
        'owner_reconciliation_server_to_server_success'
    )
    and nullif((case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'transaction_id'), '') is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
);
 then
    raise exception 'Only provider-confirmed receipts can be allocated';
  end if;

  select coalesce(sum(amount),0) into inv_alloc
  from public.invoice_payment_allocations
  where organization_id=new.organization_id
    and invoice_entry_id=new.invoice_entry_id
    and (tg_op <> 'UPDATE' or id <> new.id);
  select coalesce(sum(amount),0) into rec_alloc
  from public.invoice_payment_allocations
  where organization_id=new.organization_id
    and receipt_entry_id=new.receipt_entry_id
    and (tg_op <> 'UPDATE' or id <> new.id);

  if inv_alloc + new.amount > inv.amount then
    raise exception 'Allocation exceeds the invoice outstanding amount';
  end if;
  if rec_alloc + new.amount > rec.amount then
    raise exception 'Allocation exceeds the unallocated receipt amount';
  end if;
  return new;
end;
$function$;

comment on function public.validate_invoice_payment_allocation() is
  'Invoice allocations require a live Paystack server-to-server receipt; existing allocations are preserved for audit.';

-- Customer portal users may see a receipt only when it is backed by live Paystack
-- server-to-server evidence. Workspace members retain their existing access.
drop policy if exists global_revenue_ledger_select_member on public.global_revenue_ledger;
create policy global_revenue_ledger_select_member
on public.global_revenue_ledger
for select
to authenticated
using (
  private.is_org_member(organization_id)
  or (
    entry_type = 'invoice'
    and status = 'issued'
    and client_id is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
  or (
    entry_type = 'receipt'
    and status = 'verified'
    and client_id is not null
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'provider') = 'Paystack'
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'paystack_domain') = 'live'
    and (case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'verification') in (
        'server_to_server_success',
        'owner_reconciliation_server_to_server_success'
    )
    and nullif((case when pg_catalog.pg_input_is_valid(evidence_notes, 'jsonb')
      then evidence_notes::jsonb else '{}'::jsonb end ->> 'transaction_id'), '') is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
);
