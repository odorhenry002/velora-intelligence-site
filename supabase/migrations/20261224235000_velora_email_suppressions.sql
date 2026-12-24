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
    check (reason <> 'temporary_deferral' or hold_until is not null)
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
