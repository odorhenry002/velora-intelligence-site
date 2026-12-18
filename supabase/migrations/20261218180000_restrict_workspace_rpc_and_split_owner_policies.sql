-- Run as the migration owner. Restrict workspace creation to authenticated users and use invoker rights.
alter function public.create_organization(text) security invoker;
-- Restrict workspace creation RPC and remove overlapping owner ALL policies.
-- Applied to the production project on 2026-12-18; additive policy/grant changes only.

revoke all on function public.create_organization(text) from public, anon;
grant execute on function public.create_organization(text) to authenticated;

drop policy if exists "workspace owner manages communication policy" on public.velora_communication_policies;
create policy "workspace owner inserts communication policy"
on public.velora_communication_policies for insert to authenticated
with check (
  owner_id = (select auth.uid())
  and exists (
    select 1 from public.organizations o
    where o.id = velora_communication_policies.organization_id
      and o.owner_id = (select auth.uid())
  )
);
create policy "workspace owner updates communication policy"
on public.velora_communication_policies for update to authenticated
using (
  owner_id = (select auth.uid())
  and exists (
    select 1 from public.organizations o
    where o.id = velora_communication_policies.organization_id
      and o.owner_id = (select auth.uid())
  )
)
with check (
  owner_id = (select auth.uid())
  and exists (
    select 1 from public.organizations o
    where o.id = velora_communication_policies.organization_id
      and o.owner_id = (select auth.uid())
  )
);
create policy "workspace owner deletes communication policy"
on public.velora_communication_policies for delete to authenticated
using (
  owner_id = (select auth.uid())
  and exists (
    select 1 from public.organizations o
    where o.id = velora_communication_policies.organization_id
      and o.owner_id = (select auth.uid())
  )
);

drop policy if exists "workspace owner manages portal connectors" on public.velora_portal_connectors;
create policy "workspace owner inserts portal connectors"
on public.velora_portal_connectors for insert to authenticated
with check (
  exists (
    select 1 from public.organizations o
    where o.id = velora_portal_connectors.organization_id
      and o.owner_id = (select auth.uid())
  )
);
create policy "workspace owner updates portal connectors"
on public.velora_portal_connectors for update to authenticated
using (
  exists (
    select 1 from public.organizations o
    where o.id = velora_portal_connectors.organization_id
      and o.owner_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1 from public.organizations o
    where o.id = velora_portal_connectors.organization_id
      and o.owner_id = (select auth.uid())
  )
);
create policy "workspace owner deletes portal connectors"
on public.velora_portal_connectors for delete to authenticated
using (
  exists (
    select 1 from public.organizations o
    where o.id = velora_portal_connectors.organization_id
      and o.owner_id = (select auth.uid())
  )
);
