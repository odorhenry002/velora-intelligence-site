-- Tighten the evidence guard: Submitted requires a completed portal handoff
-- carrying this authenticated user's explicit confirmation. Replaces the RPC
-- atomically so it completes the handoff before updating job_applications.
create or replace function public.velora_guard_job_application_submitted()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status = 'Submitted' then
    if new.submitted_at is null then
      raise exception 'A Submitted application requires submitted_at evidence';
    end if;
    if nullif(btrim(coalesce(new.submission_reference,'')), '') is null
       and nullif(btrim(coalesce(new.submission_evidence_url,'')), '') is null then
      raise exception 'A Submitted application requires a submission reference or evidence URL';
    end if;
    if nullif(btrim(coalesce(new.submission_evidence_url,'')), '') is not null
       and new.submission_evidence_url !~* '^https://' then
      raise exception 'Submission evidence URL must use HTTPS';
    end if;
    if not exists (
      select 1 from public.velora_application_portal_handoffs h
      where h.application_id = new.id
        and h.organization_id = new.organization_id
        and h.state = 'completed'
        and h.evidence->>'human_confirmed_submission' = 'true'
        and h.evidence->>'confirmed_by' = auth.uid()::text
        and h.evidence->>'confirmed_at' is not null
        and coalesce(h.evidence->>'submission_reference','') = coalesce(new.submission_reference,'')
        and coalesce(h.evidence->>'submission_evidence_url','') = coalesce(new.submission_evidence_url,'')
    ) then
      raise exception 'Submitted status requires a completed handoff with matching authenticated human evidence';
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.velora_confirm_portal_submission(
  p_application_id uuid,
  p_handoff_id uuid,
  p_submission_reference text default null,
  p_submission_evidence_url text default null
)
returns jsonb
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_app public.job_applications%rowtype;
  v_handoff public.velora_application_portal_handoffs%rowtype;
  v_reference text := nullif(btrim(coalesce(p_submission_reference,'')), '');
  v_evidence text := nullif(btrim(coalesce(p_submission_evidence_url,'')), '');
  v_now timestamptz := now();
begin
  if v_user_id is null then raise insufficient_privilege using message = 'Sign-in required'; end if;
  if p_application_id is null or p_handoff_id is null then
    raise invalid_parameter_value using message = 'Application and handoff IDs are required';
  end if;
  if v_reference is null and v_evidence is null then
    raise invalid_parameter_value using message = 'Provide a submission reference or HTTPS receipt URL';
  end if;
  if v_reference is not null and length(v_reference) > 300 then
    raise invalid_parameter_value using message = 'Submission reference is too long';
  end if;
  if v_evidence is not null and (length(v_evidence) > 2048 or v_evidence !~* '^https://') then
    raise invalid_parameter_value using message = 'Evidence URL must be a valid HTTPS URL';
  end if;

  select * into v_app
  from public.job_applications
  where id = p_application_id and created_by = v_user_id
  for update;
  if not found then raise insufficient_privilege using message = 'Application not found or not owned by this user'; end if;

  if v_app.status = 'Submitted'
     and v_app.submitted_at is not null
     and coalesce(v_app.submission_reference,'') = coalesce(v_reference,'')
     and coalesce(v_app.submission_evidence_url,'') = coalesce(v_evidence,'') then
    return jsonb_build_object('ok', true, 'idempotent', true, 'application_id', v_app.id, 'status', v_app.status);
  end if;
  if v_app.status <> 'Ready for review' then
    raise check_violation using message = 'Only a prepared application can be confirmed as submitted';
  end if;

  select * into v_handoff
  from public.velora_application_portal_handoffs
  where id = p_handoff_id
    and application_id = p_application_id
    and organization_id = v_app.organization_id
    and initiated_by = v_user_id
  for update;
  if not found then raise insufficient_privilege using message = 'Active portal handoff not found or not owned by this user'; end if;
  if v_handoff.state not in ('prepared','awaiting_user','opened') then
    raise check_violation using message = 'Portal handoff is not active';
  end if;

  update public.velora_application_portal_handoffs
  set state = 'completed',
      completed_at = v_now,
      evidence = coalesce(evidence, '{}'::jsonb) || jsonb_build_object(
        'human_confirmed_submission', true,
        'confirmed_by', v_user_id,
        'confirmed_at', v_now,
        'submission_reference', v_reference,
        'submission_evidence_url', v_evidence,
        'provider_delivery_independently_verified', false
      ),
      updated_at = v_now
  where id = p_handoff_id and organization_id = v_app.organization_id;

  update public.job_applications
  set status = 'Submitted',
      submitted_at = v_now,
      submission_reference = v_reference,
      submission_evidence_url = v_evidence,
      next_action = 'Track employer acknowledgement and application outcome',
      updated_at = v_now
  where id = p_application_id and organization_id = v_app.organization_id and created_by = v_user_id;

  insert into public.velora_action_audit
    (organization_id, action_request_id, actor_id, event_type, details)
  values
    (v_app.organization_id, null, v_user_id, 'portal_submission_human_confirmed',
     jsonb_build_object(
       'application_id', p_application_id,
       'handoff_id', p_handoff_id,
       'submission_reference', v_reference,
       'submission_evidence_url', v_evidence,
       'confirmation_source', 'user_attestation',
       'external_submission_independently_verified', false
     ));

  return jsonb_build_object('ok', true, 'idempotent', false, 'application_id', p_application_id,
    'handoff_id', p_handoff_id, 'status', 'Submitted', 'submitted_at', v_now);
end;
$$;

revoke all on function public.velora_confirm_portal_submission(uuid,uuid,text,text) from public, anon;
grant execute on function public.velora_confirm_portal_submission(uuid,uuid,text,text) to authenticated;

-- Rollback: restore the prior RPC and trigger function from migration
-- 20261220160000_evidence_backed_portal_submission_confirmation.sql.
