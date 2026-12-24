-- Draft schema/security SQL only. Do not apply until reviewed and generated
-- into a timestamped Supabase migration with the Supabase CLI.
create table if not exists public.velora_email_suppressions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  email_normalized text not null,
  reason text not null check (reason in ('hard_bounce','complaint','unsubscribe','manual_do_not_contact','temporary_deferral')),
  status text not null default 'active' check (status in ('active','cleared')),
  hold_until timestamptz,
  source text,
  source_message_id text,
  source_thread_id text,
  first_seen_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  cleared_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint velora_email_suppressions_email_format check (email_normalized = lower(btrim(email_normalized)) and position('@' in email_normalized) > 1),
  constraint velora_email_suppressions_hold_check check (reason <> 'temporary_deferral' or hold_until is not null)
);
create unique index if not exists velora_email_suppressions_org_email_reason_uq
  on public.velora_email_suppressions (organization_id, email_normalized, reason);
create index if not exists velora_email_suppressions_active_lookup_idx
  on public.velora_email_suppressions (organization_id, email_normalized, status);

alter table public.velora_email_suppressions enable row level security;
revoke all on table public.velora_email_suppressions from anon, authenticated;
grant select, insert, update, delete on table public.velora_email_suppressions to service_role;

-- Authenticated CRM users may add prospects as unverified/new, but cannot self-assert
-- verification or approve themselves for external contact. Owner-controlled approval
-- must be implemented as a separate server-side operation before this is deployed.
create or replace function private.guard_prospect_contact_approval()
returns trigger
language plpgsql
as $$
declare
  allowed_next text[];
begin
  if current_user <> 'authenticated' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    if coalesce(new.verification_status, 'unverified') <> 'unverified'
       or coalesce(new.lead_status, 'new') <> 'new' then
      raise exception 'New prospects must start unverified and new; privileged review is required.';
    end if;
    return new;
  end if;

  if new.verification_status is distinct from old.verification_status then
    raise exception 'Prospect verification status can only be changed by privileged review.';
  end if;

  if old.lead_status = 'approved_to_contact'
     and (new.email is distinct from old.email
       or new.contact_basis is distinct from old.contact_basis
       or new.source_url is distinct from old.source_url
       or new.organization_id is distinct from old.organization_id) then
    raise exception 'Approved prospect recipient and evidence fields are locked pending privileged review.';
  end if;

  if new.lead_status is distinct from old.lead_status then
    if new.lead_status = 'approved_to_contact' then
      raise exception 'Contact approval must be granted through the owner-controlled approval workflow.';
    end if;
    allowed_next := case old.lead_status
      when 'new' then array['researching','qualified','do_not_contact','lost']
      when 'researching' then array['new','qualified','do_not_contact','lost']
      when 'qualified' then array['researching','do_not_contact','lost']
      when 'approved_to_contact' then array['qualified','contacted','do_not_contact','lost']
      when 'contacted' then array['replied','meeting','negotiating','won','lost','do_not_contact']
      when 'replied' then array['meeting','negotiating','won','lost','do_not_contact']
      when 'meeting' then array['negotiating','won','lost','do_not_contact']
      when 'negotiating' then array['won','lost','do_not_contact']
      when 'won' then array['do_not_contact']
      when 'lost' then array['do_not_contact']
      else array[]::text[]
    end;
    if not (new.lead_status = any(allowed_next)) then
      raise exception 'Invalid prospect pipeline transition.';
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_prospect_contact_approval on public.global_sales_prospects;
create trigger trg_guard_prospect_contact_approval
before insert or update of verification_status, lead_status, email, contact_basis, source_url, organization_id
on public.global_sales_prospects
for each row execute function private.guard_prospect_contact_approval();
