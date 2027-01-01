-- Applied to production as Supabase migration:
-- consolidate_customer_portal_policies_and_index_commerce_foreign_keys
-- Combines equivalent customer-portal and workspace-member SELECT policies,
-- preserving the existing OR access semantics while avoiding multiple
-- permissive-policy evaluation for the same table/action.
drop policy if exists clients_customer_portal_select on public.clients;
drop policy if exists clients_select_member on public.clients;
create policy clients_select_member on public.clients
for select to authenticated
using (
  private.is_org_member(organization_id)
  or exists (
    select 1 from public.client_portal_access a
    where a.organization_id = clients.organization_id
      and a.client_id = clients.id
      and a.user_id = (select auth.uid())
      and a.enabled = true
  )
);

drop policy if exists global_revenue_ledger_customer_portal_select on public.global_revenue_ledger;
drop policy if exists global_revenue_ledger_select_member on public.global_revenue_ledger;
create policy global_revenue_ledger_select_member on public.global_revenue_ledger
for select to authenticated
using (
  private.is_org_member(organization_id)
  or (
    entry_type = 'invoice' and status = 'issued' and client_id is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
  or (
    entry_type = 'receipt' and status = 'verified' and client_id is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
);

drop policy if exists invoice_line_items_customer_portal_select on public.invoice_line_items;
drop policy if exists invoice_line_items_select_member on public.invoice_line_items;
create policy invoice_line_items_select_member on public.invoice_line_items
for select to authenticated
using (
  private.is_org_member(organization_id)
  or exists (
    select 1
    from public.global_revenue_ledger g
    join public.client_portal_access a
      on a.organization_id = g.organization_id
     and a.client_id = g.client_id
    where g.id = invoice_line_items.invoice_entry_id
      and g.organization_id = invoice_line_items.organization_id
      and g.entry_type = 'invoice'
      and g.status = 'issued'
      and a.user_id = (select auth.uid())
      and a.enabled = true
  )
);

drop policy if exists invoice_payment_allocations_customer_portal_select on public.invoice_payment_allocations;
drop policy if exists invoice_payment_allocations_select_member on public.invoice_payment_allocations;
create policy invoice_payment_allocations_select_member on public.invoice_payment_allocations
for select to authenticated
using (
  private.is_org_member(organization_id)
  or exists (
    select 1
    from public.global_revenue_ledger g
    join public.client_portal_access a
      on a.organization_id = g.organization_id
     and a.client_id = g.client_id
    where g.id = invoice_payment_allocations.invoice_entry_id
      and g.organization_id = invoice_payment_allocations.organization_id
      and g.entry_type = 'invoice'
      and g.status = 'issued'
      and a.user_id = (select auth.uid())
      and a.enabled = true
  )
);

create index if not exists commerce_provider_connections_created_by_idx
  on private.commerce_provider_connections (created_by);
create index if not exists commerce_integration_audit_actor_user_id_idx
  on private.commerce_integration_audit (actor_user_id);
create index if not exists commerce_integration_audit_connection_id_idx
  on private.commerce_integration_audit (connection_id);
create index if not exists commerce_oauth_states_organization_id_idx
  on private.commerce_oauth_states (organization_id);
create index if not exists commerce_oauth_states_user_id_idx
  on private.commerce_oauth_states (user_id);
create index if not exists commerce_variants_product_tenant_idx
  on private.commerce_variants (product_id, connection_id, organization_id);
create index if not exists commerce_inventory_location_tenant_idx
  on private.commerce_inventory_levels (location_id, connection_id, organization_id);
create index if not exists commerce_inventory_variant_tenant_idx
  on private.commerce_inventory_levels (variant_id, connection_id, organization_id);

drop index if exists private.commerce_sync_jobs_org_status_idx;
