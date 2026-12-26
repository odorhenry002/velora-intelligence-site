-- Harden action approval state and audit integrity.
-- Client-created requests always enter human review. Only the workspace owner
-- can approve/reject through the existing owner-only UPDATE policy. A trigger
-- records those transitions; clients cannot insert or truncate audit history.
-- Trusted service-role workers retain their existing execution permissions.

create or replace function public.velora_guard_action_request_integrity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner_id uuid;
  v_authenticated boolean := coalesce(auth.role(), '') = 'authenticated';
  v_service boolean := coalesce(auth.role(), '') = 'service_role';
begin
  if v_service then
    return new;
  end if;

  if not v_authenticated or auth.uid() is null then
    raise insufficient_privilege using message = 'Authenticated workspace user required';
  end if;

  if tg_op = 'INSERT' then
    -- Never accept client-supplied approval, queue, execution, or result state.
    new.status := 'pending_approval';
    new.requires_human_approval := true;
    new.approved_by := null;
    new.approved_at := null;
    new.executed_at := null;
    new.result := null;
    return new;
  end if;

  select o.owner_id into v_owner_id
  from public.organizations o
  where o.id = old.organization_id;

  if new.organization_id is distinct from old.organization_id
     or new.created_by is distinct from old.created_by then
    raise insufficient_privilege using message = 'Action ownership cannot be changed';
  end if;

  if new.requires_human_approval is distinct from true then
    raise insufficient_privilege using message = 'Human approval cannot be disabled by a client';
  end if;

  if new.approved_by is distinct from old.approved_by
     or new.approved_at is distinct from old.approved_at
     or new.executed_at is distinct from old.executed_at then
    if not (
      old.status = 'pending_approval'
      and new.status in ('approved', 'rejected')
      and v_owner_id = auth.uid()
    ) then
      raise insufficient_privilege using message = 'Approval and execution metadata can only change during an owner decision';
    end if;
  end if;

  if new.status is distinct from old.status then
    if old.status <> 'pending_approval'
       or new.status not in ('approved', 'rejected')
       or v_owner_id is distinct from auth.uid() then
      raise insufficient_privilege using message = 'Only the workspace owner can approve or reject a pending action';
    end if;

    if new.status = 'approved' then
      if new.action_type is distinct from old.action_type
         or new.application_id is distinct from old.application_id
         or new.title is distinct from old.title
         or new.recipient is distinct from old.recipient
         or new.subject is distinct from old.subject
         or new.message_body is distinct from old.message_body
         or new.target_url is distinct from old.target_url
         or new.payload is distinct from old.payload
         or new.risk_level is distinct from old.risk_level then
        raise insufficient_privilege using message = 'Review and save action content before approving it';
      end if;
      if new.approved_by is distinct from auth.uid() or new.approved_at is null then
        raise check_violation using message = 'Approval must identify the authenticated workspace owner and timestamp';
      end if;
      if new.executed_at is not null then
        raise check_violation using message = 'Approval does not mean execution';
      end if;
    else
      new.approved_by := null;
      new.approved_at := null;
      new.executed_at := null;
    end if;
  elsif old.status in ('approved', 'executing', 'sending', 'executed', 'completed') and (
    new.action_type is distinct from old.action_type
    or new.application_id is distinct from old.application_id
    or new.title is distinct from old.title
    or new.recipient is distinct from old.recipient
    or new.subject is distinct from old.subject
    or new.message_body is distinct from old.message_body
    or new.target_url is distinct from old.target_url
    or new.payload is distinct from old.payload
    or new.risk_level is distinct from old.risk_level
  ) then
    raise insufficient_privilege using message = 'Approved action content is immutable';
  end if;

  return new;
end;
$$;

revoke all on function public.velora_guard_action_request_integrity() from public, anon, authenticated;

drop trigger if exists trg_velora_guard_action_request_integrity on public.velora_action_requests;
create trigger trg_velora_guard_action_request_integrity
before insert or update on public.velora_action_requests
for each row execute function public.velora_guard_action_request_integrity();

create or replace function public.velora_record_action_request_audit()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid;
  v_event_type text;
begin
  -- Trusted server workers retain their own execution/audit paths.
  if coalesce(auth.role(), '') = 'service_role' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    v_actor_id := coalesce(auth.uid(), new.created_by);
    v_event_type := 'action_requested';
  else
    if new.status is not distinct from old.status then
      return new;
    end if;
    v_actor_id := coalesce(auth.uid(), new.approved_by, new.created_by);
    v_event_type := case new.status
      when 'approved' then 'human_approved'
      when 'rejected' then 'human_rejected'
      else null
    end;
    if v_event_type is null then
      return new;
    end if;
  end if;

  insert into public.velora_action_audit
    (organization_id, action_request_id, actor_id, event_type, details)
  values
    (new.organization_id, new.id, v_actor_id, v_event_type,
     jsonb_build_object(
       'action_type', new.action_type,
       'title', new.title,
       'status', new.status,
       'requires_human_approval', new.requires_human_approval
     ));

  return new;
end;
$$;

revoke all on function public.velora_record_action_request_audit() from public, anon, authenticated;

drop trigger if exists trg_velora_record_action_request_audit on public.velora_action_requests;
create trigger trg_velora_record_action_request_audit
after insert or update of status on public.velora_action_requests
for each row execute function public.velora_record_action_request_audit();

-- Only a fixed, owner-authored communication-policy event is accepted from
-- the browser. Approval/request events are written by database triggers.
create or replace function public.velora_record_policy_audit(p_organization_id uuid, p_details jsonb default '{}'::jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null or coalesce(auth.role(), '') <> 'authenticated' then
    raise insufficient_privilege using message = 'Authenticated workspace owner required';
  end if;

  if not exists (
    select 1 from public.organizations o
    where o.id = p_organization_id and o.owner_id = v_user_id
  ) then
    raise insufficient_privilege using message = 'Workspace owner record not found';
  end if;

  insert into public.velora_action_audit
    (organization_id, action_request_id, actor_id, event_type, details)
  values
    (p_organization_id, null, v_user_id, 'communication_policy_updated',
     coalesce(p_details, '{}'::jsonb));
end;
$$;

revoke all on function public.velora_record_policy_audit(uuid,jsonb) from public, anon;
grant execute on function public.velora_record_policy_audit(uuid,jsonb) to authenticated;

-- RLS does not protect TRUNCATE. Remove all client-side audit mutation rights.
drop policy if exists "members create action audit" on public.velora_action_audit;
revoke all on table public.velora_action_audit from public, anon, authenticated;
grant select on table public.velora_action_audit to authenticated;

-- The audit stream is append-only even for the privileged application role.
-- Service workers may read and append, but cannot rewrite or erase history.
revoke update, delete, truncate, references, trigger on table public.velora_action_audit
  from service_role;
grant select, insert on table public.velora_action_audit to service_role;

create or replace function public.velora_reject_action_audit_mutation()
returns trigger
language plpgsql
set search_path = ''
as $audit$
begin
  raise insufficient_privilege using message = 'Action audit is append-only';
end;
$audit$;
revoke all on function public.velora_reject_action_audit_mutation()
  from public, anon, authenticated, service_role;

drop trigger if exists trg_velora_action_audit_no_row_mutation on public.velora_action_audit;
create trigger trg_velora_action_audit_no_row_mutation
before update or delete on public.velora_action_audit
for each row execute function public.velora_reject_action_audit_mutation();

drop trigger if exists trg_velora_action_audit_no_truncate on public.velora_action_audit;
create trigger trg_velora_action_audit_no_truncate
before truncate on public.velora_action_audit
for each statement execute function public.velora_reject_action_audit_mutation();

-- Keep existing action-request SELECT/INSERT/UPDATE behavior, but remove
-- non-RLS privileges that are not needed by the browser.
revoke truncate, references, trigger on table public.velora_action_requests
  from public, anon, authenticated;
revoke all on table public.velora_action_requests from anon;

comment on function public.velora_guard_action_request_integrity() is
  'Forces client-created actions into human review and protects owner approval metadata and approved content.';
comment on function public.velora_record_action_request_audit() is
  'Writes immutable request and owner-decision audit events from trusted database triggers.';
comment on function public.velora_record_policy_audit(uuid,jsonb) is
  'Records the fixed communication_policy_updated event for the authenticated workspace owner only.';


-- Finalize a provider-accepted email and its audit event in one transaction.
-- Only the trusted service role may call this after receiving Gmail's message ID.
create or replace function public.velora_finalize_action_email_send(
  p_action_id uuid,
  p_provider_message_id text,
  p_thread_id text,
  p_actor_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_action public.velora_action_requests%rowtype;
  v_owner_id uuid;
  v_result jsonb;
begin
  if coalesce(auth.role(), '') <> 'service_role' then
    raise insufficient_privilege using message = 'Trusted email dispatcher required';
  end if;
  if p_provider_message_id is null or length(trim(p_provider_message_id)) = 0 then
    raise check_violation using message = 'Provider message ID is required';
  end if;

  select o.owner_id into v_owner_id
  from public.organizations o
  join public.velora_action_requests a on a.organization_id = o.id
  where a.id = p_action_id;

  if v_owner_id is null or p_actor_id is distinct from v_owner_id then
    raise insufficient_privilege using message = 'Email action actor must be the workspace owner';
  end if;

  v_result := jsonb_build_object(
    'provider', 'gmail',
    'provider_message_id', p_provider_message_id,
    'thread_id', p_thread_id,
    'note', 'Gmail confirmed message acceptance.'
  );

  update public.velora_action_requests
  set status = 'executed',
      executed_at = now(),
      result = v_result,
      updated_at = now()
  where id = p_action_id
    and status = 'sending'
    and executed_at is null
  returning * into v_action;

  if not found then
    raise serialization_failure using message = 'Email action is not in the expected sending state';
  end if;

  insert into public.velora_action_audit
    (organization_id, action_request_id, actor_id, event_type, details)
  values
    (v_action.organization_id, v_action.id, p_actor_id, 'email_sent', v_result);

  return v_result;
end;
$function$;

revoke all on function public.velora_finalize_action_email_send(uuid,text,text,uuid)
  from public, anon, authenticated;
grant execute on function public.velora_finalize_action_email_send(uuid,text,text,uuid)
  to service_role;

comment on function public.velora_finalize_action_email_send(uuid,text,text,uuid) is
  'Atomically records Gmail acceptance and the matching email_sent audit event; service-role dispatcher only.';

-- Rollback (only after restoring the prior UI and accepting the prior risk):
-- drop trigger if exists trg_velora_guard_action_request_integrity on public.velora_action_requests;
-- drop trigger if exists trg_velora_record_action_request_audit on public.velora_action_requests;
-- drop function if exists public.velora_guard_action_request_integrity();
-- drop function if exists public.velora_record_action_request_audit();
-- drop function if exists public.velora_record_policy_audit(uuid,jsonb);
-- Recreate the prior client audit INSERT policy and restore the previous grants.
