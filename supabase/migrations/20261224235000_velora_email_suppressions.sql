-- Private, service-role-only suppression register for all outbound email routes.
create table if not exists public.velora_email_suppressions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  email_normalized text not null
    check (email_normalized = lower(btrim(email_normalized))),
  reason text not null
    check (reason in ('hard_bounce','complaint','unsubscribe','manual_do_not_contact','temporary_deferral')),
  status text not null default 'active'
    check (status in ('active','cleared')),
  hold_until timestamptz,
  source text,
  source_message_id text,
  source_thread_id text,
  evidence jsonb not null default '{}'::jsonb,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  cleared_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint velora_email_suppressions_hold_reason_check
    check ((reason = 'temporary_deferral' and hold_until is not null)
        or (reason <> 'temporary_deferral' and hold_until is null))
);

create unique index if not exists velora_email_suppressions_one_active_reason
  on public.velora_email_suppressions (organization_id, email_normalized, reason)
  where status = 'active';

create index if not exists velora_email_suppressions_lookup_idx
  on public.velora_email_suppressions (organization_id, email_normalized, status, hold_until);

alter table public.velora_email_suppressions enable row level security;
revoke all on table public.velora_email_suppressions from public, anon, authenticated;
grant select, insert, update, delete on table public.velora_email_suppressions to service_role;

comment on table public.velora_email_suppressions is
  'Private outbound email suppression and temporary deferral register. Access is service-role only; no client policies are defined.';

-- Browser-side prospect status fields are workflow hints, not trusted proof.
-- Only the workspace owner (or server-side service role) may set verified/approved states.
create or replace function public.enforce_sales_prospect_approval()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  workspace_owner uuid;
begin
  if (tg_op = 'INSERT' and (new.verification_status = 'verified' or new.lead_status = 'approved_to_contact'))
     or (tg_op = 'UPDATE' and (
       (old.verification_status is distinct from new.verification_status and new.verification_status = 'verified')
       or (old.lead_status is distinct from new.lead_status and new.lead_status = 'approved_to_contact')
     )) then
    select o.owner_id into workspace_owner
    from public.organizations o
    where o.id = new.organization_id;

    if coalesce(auth.role(), '') <> 'service_role' and auth.uid() is distinct from workspace_owner then
      raise exception 'Only the workspace owner may verify a prospect or approve contact.';
    end if;
  end if;

  if new.lead_status = 'approved_to_contact' and (
    new.verification_status <> 'verified'
    or new.contact_basis <> 'public_business_contact'
    or coalesce(new.source_url, '') !~* '^https://'
  ) then
    raise exception 'Contact approval requires a verified prospect, public business contact basis, and HTTPS evidence URL.';
  end if;

  if tg_op = 'UPDATE' and old.lead_status = 'do_not_contact'
     and new.lead_status <> 'do_not_contact' then
    raise exception 'Do Not Contact is locked; create a separately reviewed prospect record if lawful contact basis changes.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_sales_prospect_approval on public.global_sales_prospects;
create trigger trg_enforce_sales_prospect_approval
before insert or update of verification_status, lead_status, contact_basis, source_url
on public.global_sales_prospects
for each row execute function public.enforce_sales_prospect_approval();

revoke all on function public.enforce_sales_prospect_approval() from public, anon, authenticated;
