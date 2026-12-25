-- Enforce workspace-owner decisions through a narrow RPC.
-- Also prevent authenticated clients from inserting pre-approved or executed rows.
-- This migration is intentionally not applied to production by this change.
begin;

create or replace function public.velora_guard_action_request_client_insert()
returns trigger
language plpgsql
set search_path = ''
as $function$
begin
  if auth.role() = 'authenticated' then
    if new.status not in ('draft', 'pending_approval', 'queued')
       or new.approved_by is not null
       or new.approved_at is not null
       or new.executed_at is not null then
      raise exception 'Client-created actions must start unapproved and unexecuted'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$function$;

revoke all on function public.velora_guard_action_request_client_insert() from public, anon, authenticated;

drop trigger if exists trg_guard_action_request_client_insert
  on public.velora_action_requests;
create trigger trg_guard_action_request_client_insert
  before insert on public.velora_action_requests
  for each row execute function public.velora_guard_action_request_client_insert();

create or replace function public.velora_decide_action_request(
  p_action_id uuid,
  p_decision text
)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_actor uuid := auth.uid();
  v_organization_id uuid;
begin
  if v_actor is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;
  if p_decision is null or p_decision not in ('approved', 'rejected') then
    raise exception 'Decision must be approved or rejected' using errcode = '22023';
  end if;

  select a.organization_id into v_organization_id
  from public.velora_action_requests as a
  join public.organizations as o on o.id = a.organization_id
  where a.id = p_action_id
    and o.owner_id = v_actor
    and a.status = 'pending_approval'
  for update of a;

  if not found then
    raise exception 'Action not found, not owned by caller, or no longer awaiting approval'
      using errcode = '42501';
  end if;

  update public.velora_action_requests
  set status = p_decision,
      approved_by = case when p_decision = 'approved' then v_actor else null end,
      approved_at = case when p_decision = 'approved' then now() else null end,
      result = jsonb_build_object('note',
        case when p_decision = 'approved'
          then 'Human approved the next controlled step. This does not indicate sending, submission or signature.'
          else 'Rejected by workspace owner.' end),
      updated_at = now()
  where id = p_action_id
    and organization_id = v_organization_id
    and status = 'pending_approval';

  if not found then
    raise exception 'Action decision lost a concurrent state transition'
      using errcode = '40001';
  end if;
end;
$function$;

revoke all on function public.velora_decide_action_request(uuid, text)
  from public, anon;
grant execute on function public.velora_decide_action_request(uuid, text)
  to authenticated;

revoke update, references, trigger, truncate
  on table public.velora_action_requests
  from authenticated;

drop policy if exists "workspace owners update action requests"
  on public.velora_action_requests;

revoke references, trigger, truncate
  on table public.velora_action_requests
  from anon;

commit;
