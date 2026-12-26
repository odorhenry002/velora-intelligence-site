-- Trusted, prospect-bound enqueue path for low-risk business outreach only.
-- This function is service-role-only and never handles applications, contracts,
-- negotiation, pricing, or other actions that require a human decision.

create table if not exists public.velora_auto_email_enqueue_keys (
  organization_id uuid not null references public.organizations(id) on delete restrict,
  idempotency_key_digest text not null,
  action_request_id uuid not null unique references public.velora_action_requests(id) on delete restrict,
  content_digest text not null,
  created_at timestamptz not null default now(),
  primary key (organization_id, idempotency_key_digest)
);
alter table public.velora_auto_email_enqueue_keys enable row level security;
revoke all on table public.velora_auto_email_enqueue_keys from public, anon, authenticated, service_role;

create or replace function public.velora_reject_auto_email_enqueue_key_mutation()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise insufficient_privilege using message = 'Automatic enqueue idempotency records are immutable';
end;
$$;
revoke all on function public.velora_reject_auto_email_enqueue_key_mutation() from public, anon, authenticated, service_role;
drop trigger if exists trg_velora_auto_email_enqueue_key_no_mutation on public.velora_auto_email_enqueue_keys;
create trigger trg_velora_auto_email_enqueue_key_no_mutation
before update or delete on public.velora_auto_email_enqueue_keys
for each row execute function public.velora_reject_auto_email_enqueue_key_mutation();
drop trigger if exists trg_velora_auto_email_enqueue_key_no_truncate on public.velora_auto_email_enqueue_keys;
create trigger trg_velora_auto_email_enqueue_key_no_truncate
before truncate on public.velora_auto_email_enqueue_keys
for each statement execute function public.velora_reject_auto_email_enqueue_key_mutation();

create or replace function public.velora_enqueue_trusted_business_outreach(
  p_organization_id uuid,
  p_prospect_id uuid,
  p_subject text,
  p_message_body text,
  p_idempotency_key text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $enqueue$
declare
  v_owner_id uuid;
  v_policy public.velora_communication_policies%rowtype;
  v_prospect public.global_sales_prospects%rowtype;
  v_action public.velora_action_requests%rowtype;
  v_recipient text;
  v_subject text := btrim(coalesce(p_subject, ''));
  v_body text := btrim(coalesce(p_message_body, ''));
  v_key_digest text;
  v_content_digest text;
  v_existing public.velora_auto_email_enqueue_keys%rowtype;
  v_existing_action public.velora_action_requests%rowtype;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise insufficient_privilege using message = 'Trusted business-outreach enqueue worker required';
  end if;
  if p_organization_id is null or p_prospect_id is null then
    raise check_violation using message = 'Workspace and prospect are required';
  end if;
  if coalesce(p_idempotency_key, '') !~ '^[A-Za-z0-9._:-]{8,128}$' then
    raise check_violation using message = 'A valid 8-128 character idempotency key is required';
  end if;
  if length(v_subject) < 3 or length(v_subject) > 180
     or v_subject ~ '[[:cntrl:]]' or v_subject ~ '[<>]' then
    raise check_violation using message = 'Subject is invalid or outside the permitted length';
  end if;
  if length(v_body) < 20 or length(v_body) > 8000
     or v_body ~ '[[:cntrl:]]' or v_body ~ '<[^>]+>' then
    raise check_violation using message = 'Message must be plain text between 20 and 8000 characters';
  end if;
  -- These topics always require human review; do not infer approval from a
  -- caller-supplied risk flag or payload field.
  if v_subject || ' ' || v_body ~* '\m(price|pricing|quote|quotation|cost|fee|commission|payment|invoice|contract|agreement|terms|negotiate|negotiation|discount|refund|guarantee|liability|warranty|exclusivity|binding|sign|signature|employment|job application|cv|resume)\M' then
    raise insufficient_privilege using message = 'Message content requires human review and cannot use automatic business outreach';
  end if;

  select o.owner_id into v_owner_id
  from public.organizations o
  where o.id = p_organization_id;
  if v_owner_id is null then
    raise no_data_found using message = 'Workspace not found';
  end if;
  select p.* into v_policy
  from public.velora_communication_policies p
  where p.organization_id = p_organization_id;
  if not found or not v_policy.email_enabled or not v_policy.auto_send_enabled
     or v_policy.auto_negotiate_enabled
     or v_policy.approval_required_for_external_messages
     or coalesce(v_policy.max_auto_emails_per_day, 0) < 1 then
    raise insufficient_privilege using message = 'Workspace policy does not permit automatic business outreach';
  end if;

  select p.* into v_prospect
  from public.global_sales_prospects p
  where p.id = p_prospect_id and p.organization_id = p_organization_id
  for update;
  if not found then
    raise no_data_found using message = 'Workspace prospect not found';
  end if;
  v_recipient := lower(btrim(coalesce(v_prospect.email, '')));
  if v_recipient !~ '^[a-z0-9.!#$%&''*+/=?^_`{|}~-]+@[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$' then
    raise check_violation using message = 'Prospect recipient email is invalid';
  end if;
  if v_prospect.verification_status <> 'verified'
     or v_prospect.contact_basis <> 'public_business_contact'
     or v_prospect.lead_status <> 'approved_to_contact'
     or coalesce(v_prospect.source_url, '') !~* '^https://([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?([/?#][^[:space:]]*)?$' then
    raise insufficient_privilege using message = 'Prospect lacks verified public-business-contact evidence or contact approval';
  end if;
  if exists (
    select 1 from public.velora_email_suppressions s
    where s.organization_id = p_organization_id
      and s.email_normalized = v_recipient
      and s.status = 'active'
      and (s.hold_until is null or s.hold_until > now())
  ) then
    raise insufficient_privilege using message = 'Prospect recipient is on the workspace suppression list';
  end if;

  v_key_digest := encode(extensions.digest(convert_to(p_idempotency_key, 'UTF8'), 'sha256'), 'hex');
  v_content_digest := encode(extensions.digest(convert_to(jsonb_build_object(
    'organization_id', p_organization_id,
    'prospect_id', p_prospect_id,
    'recipient', v_recipient,
    'subject', v_subject,
    'message_body', v_body,
    'category', 'business_outreach'
  )::text, 'UTF8'), 'sha256'), 'hex');
  perform pg_advisory_xact_lock(hashtextextended(p_organization_id::text || ':' || v_key_digest, 0));
  select * into v_existing from public.velora_auto_email_enqueue_keys
  where organization_id = p_organization_id and idempotency_key_digest = v_key_digest;
  if found then
    if v_existing.content_digest <> v_content_digest then
      raise unique_violation using message = 'Idempotency key was already used for different message content';
    end if;
    select * into v_existing_action from public.velora_action_requests
    where id = v_existing.action_request_id;
    if not found then
      raise integrity_constraint_violation using message = 'Idempotency record references a missing action';
    end if;
    return jsonb_build_object(
      'queued', v_existing_action.status = 'queued',
      'already_exists', true,
      'action_id', v_existing_action.id,
      'status', v_existing_action.status
    );
  end if;

  insert into public.velora_action_requests (
    organization_id, created_by, application_id, action_type, status, title,
    recipient, subject, message_body, payload, risk_level, requires_human_approval
  ) values (
    p_organization_id, v_owner_id, null, 'email', 'queued',
    'Business outreach: ' || coalesce(nullif(btrim(v_prospect.company_name), ''), 'verified prospect'),
    v_recipient, v_subject, v_body,
    jsonb_build_object(
      'auto_send_category', 'business_outreach',
      'prospect_id', v_prospect.id,
      'prospect_verification_status', v_prospect.verification_status,
      'contact_basis', v_prospect.contact_basis,
      'prospect_source_url', v_prospect.source_url,
      'contains_price_or_terms', false,
      'contract_related', false
    ),
    'normal', false
  ) returning * into v_action;

  perform public.velora_authorize_auto_email_action(v_action.id);
  insert into public.velora_auto_email_enqueue_keys(
    organization_id, idempotency_key_digest, action_request_id, content_digest
  ) values (p_organization_id, v_key_digest, v_action.id, v_content_digest);
  insert into public.velora_action_audit(
    organization_id, action_request_id, actor_id, event_type, details
  ) values (
    p_organization_id, v_action.id, v_owner_id, 'email_auto_enqueued',
    jsonb_build_object(
      'category', 'business_outreach',
      'prospect_id', v_prospect.id,
      'recipient_domain', split_part(v_recipient, '@', 2),
      'content_digest', public.velora_action_content_digest(v_action),
      'idempotency_key_digest', v_key_digest
    )
  );
  return jsonb_build_object(
    'queued', true,
    'already_exists', false,
    'action_id', v_action.id,
    'status', v_action.status
  );
end;
$enqueue$;

revoke all on function public.velora_enqueue_trusted_business_outreach(uuid,uuid,text,text,text)
  from public, anon, authenticated;
grant execute on function public.velora_enqueue_trusted_business_outreach(uuid,uuid,text,text,text)
  to service_role;

comment on function public.velora_enqueue_trusted_business_outreach(uuid,uuid,text,text,text) is
  'Trusted, idempotent enqueue for verified public business contacts and low-risk plain-text outreach only. Application, negotiation, pricing, contract and other restricted messages remain human-reviewed.';
