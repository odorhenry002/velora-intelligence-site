-- Atomically record an application-task approval decision and its audit event.
-- This migration must be tested in staging before any production application.
CREATE OR REPLACE FUNCTION public.velora_decide_automation_job_approval(
  p_job_id uuid,
  p_approver_id uuid,
  p_approve boolean,
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_job public.automation_jobs%ROWTYPE;
  v_owner_id uuid;
  v_role text;
  v_status text;
  v_now timestamptz := now();
  v_reason text := left(coalesce(nullif(btrim(p_reason), ''), 'Rejected by workspace approver'), 1000);
BEGIN
  IF p_job_id IS NULL OR p_approver_id IS NULL OR p_approve IS NULL THEN
    RAISE EXCEPTION 'Job, approver and decision are required' USING errcode = '22023';
  END IF;

  SELECT * INTO v_job
  FROM public.automation_jobs
  WHERE id = p_job_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Automation task not found' USING errcode = '42501';
  END IF;
  IF v_job.status <> 'waiting_human' OR v_job.requires_human_approval IS NOT TRUE THEN
    RAISE EXCEPTION 'Task is not awaiting human approval' USING errcode = '40001';
  END IF;

  SELECT o.owner_id, m.role
  INTO v_owner_id, v_role
  FROM public.organizations o
  LEFT JOIN public.organization_members m
    ON m.organization_id = o.id AND m.user_id = p_approver_id
  WHERE o.id = v_job.organization_id;

  IF NOT FOUND OR (v_owner_id <> p_approver_id AND lower(coalesce(v_role, '')) NOT IN ('owner', 'admin')) THEN
    RAISE EXCEPTION 'Workspace owner or administrator permission required' USING errcode = '42501';
  END IF;

  v_status := CASE WHEN p_approve THEN 'queued' ELSE 'cancelled' END;

  UPDATE public.automation_jobs
  SET status = v_status,
      approved_by = CASE WHEN p_approve THEN p_approver_id ELSE NULL END,
      approved_at = CASE WHEN p_approve THEN v_now ELSE NULL END,
      approval_reason = CASE WHEN p_approve THEN approval_reason ELSE v_reason END,
      available_at = CASE WHEN p_approve THEN v_now ELSE available_at END,
      output = coalesce(output, '{}'::jsonb) || jsonb_build_object(
        'approval_decision', CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END,
        'approval_decided_at', v_now,
        'approval_decided_by', p_approver_id
      ),
      updated_at = v_now
  WHERE id = p_job_id
    AND status = 'waiting_human'
    AND requires_human_approval IS TRUE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Task approval lost a concurrent state transition' USING errcode = '40001';
  END IF;

  INSERT INTO public.automation_job_events(
    organization_id, job_id, actor_id, event_type, message, details
  ) VALUES (
    v_job.organization_id,
    p_job_id,
    p_approver_id,
    CASE WHEN p_approve THEN 'approved' ELSE 'rejected' END,
    CASE WHEN p_approve THEN 'Human approval granted; task returned to queue' ELSE 'Human approval rejected; task cancelled' END,
    jsonb_build_object('reason', nullif(btrim(p_reason), ''), 'decision', v_status)
  );

  RETURN jsonb_build_object('ok', true, 'status', v_status, 'decided_at', v_now);
END;
$function$;

REVOKE ALL ON FUNCTION public.velora_decide_automation_job_approval(uuid,uuid,boolean,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.velora_decide_automation_job_approval(uuid,uuid,boolean,text)
  TO service_role;
