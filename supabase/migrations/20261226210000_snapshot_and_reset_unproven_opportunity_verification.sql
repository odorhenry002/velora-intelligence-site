-- Preserve legacy verification values for audit, but do not continue trusting
-- flags whose writer provenance cannot be established from production history.
-- This is an additive snapshot plus fail-closed reset; no opportunity rows are deleted.

create table if not exists public.sector_opportunity_verification_legacy_snapshot (
  opportunity_id uuid primary key references public.sector_opportunities(id) on delete restrict,
  organization_id uuid not null references public.organizations(id) on delete restrict,
  source_verified boolean not null,
  current_status_verification text not null,
  current_status_checked_at timestamptz,
  eligibility_status text not null,
  eligible_countries text[] not null,
  workflow_status text not null,
  snapshot_at timestamptz not null default now(),
  snapshot_reason text not null
);

create index if not exists sector_opportunity_verification_legacy_snapshot_org_idx
  on public.sector_opportunity_verification_legacy_snapshot (organization_id, snapshot_at desc);

alter table public.sector_opportunity_verification_legacy_snapshot enable row level security;
drop policy if exists sector_opportunity_verification_legacy_snapshot_owner_select
  on public.sector_opportunity_verification_legacy_snapshot;
create policy sector_opportunity_verification_legacy_snapshot_owner_select
  on public.sector_opportunity_verification_legacy_snapshot
  for select to authenticated
  using (exists (
    select 1 from public.organizations o
    where o.id = organization_id and o.owner_id = (select auth.uid())
  ));

revoke all on public.sector_opportunity_verification_legacy_snapshot
  from public, anon, authenticated, service_role;
grant select on public.sector_opportunity_verification_legacy_snapshot to authenticated;

create or replace function public.velora_reject_legacy_verification_snapshot_mutation()
returns trigger
language plpgsql
set search_path = ''
as $legacy_snapshot$
begin
  raise insufficient_privilege using message = 'Legacy verification snapshot is append-only';
end;
$legacy_snapshot$;

revoke all on function public.velora_reject_legacy_verification_snapshot_mutation()
  from public, anon, authenticated, service_role;

drop trigger if exists trg_sector_opportunity_legacy_snapshot_no_row_mutation
  on public.sector_opportunity_verification_legacy_snapshot;
create trigger trg_sector_opportunity_legacy_snapshot_no_row_mutation
before update or delete on public.sector_opportunity_verification_legacy_snapshot
for each row execute function public.velora_reject_legacy_verification_snapshot_mutation();

drop trigger if exists trg_sector_opportunity_legacy_snapshot_no_truncate
  on public.sector_opportunity_verification_legacy_snapshot;
create trigger trg_sector_opportunity_legacy_snapshot_no_truncate
before truncate on public.sector_opportunity_verification_legacy_snapshot
for each statement execute function public.velora_reject_legacy_verification_snapshot_mutation();

insert into public.sector_opportunity_verification_legacy_snapshot (
  opportunity_id, organization_id, source_verified, current_status_verification,
  current_status_checked_at, eligibility_status, eligible_countries, workflow_status, snapshot_reason
)
select
  s.id, s.organization_id, s.source_verified, s.current_status_verification,
  s.current_status_checked_at, s.eligibility_status, s.eligible_countries, s.status,
  'Legacy verification values have no trustworthy per-record writer provenance; retained for audit but reset pending independent re-verification.'
from public.sector_opportunities s
where s.source_verified is true
   or s.current_status_verification <> 'unverified'
   or s.current_status_checked_at is not null
   or s.eligibility_status <> 'unassessed'
   or cardinality(s.eligible_countries) > 0
on conflict (opportunity_id) do nothing;

update public.sector_opportunities
set source_verified = false,
    current_status_verification = 'unverified',
    current_status_checked_at = null,
    eligibility_status = 'unassessed',
    eligible_countries = array[]::text[],
    status = case when status = 'qualified' then 'screening' else status end,
    updated_at = now()
where source_verified is true
   or current_status_verification <> 'unverified'
   or current_status_checked_at is not null
   or eligibility_status <> 'unassessed'
   or cardinality(eligible_countries) > 0;

comment on table public.sector_opportunity_verification_legacy_snapshot is
  'Immutable snapshot of legacy opportunity verification flags reset because their writer provenance could not be established. Snapshot values are historical, not trusted evidence.';
