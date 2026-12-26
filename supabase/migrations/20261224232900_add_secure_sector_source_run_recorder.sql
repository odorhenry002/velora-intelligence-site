CREATE OR REPLACE FUNCTION public.record_sector_source_run(
  p_organization_id uuid,
  p_source_name text,
  p_importer_key text,
  p_trigger_type text,
  p_status text,
  p_idempotency_key text,
  p_fetched_count integer,
  p_candidate_count integer,
  p_inserted_count integer,
  p_duplicate_count integer,
  p_rejected_count integer,
  p_error_count integer,
  p_error_summary text,
  p_result_summary jsonb,
  p_started_at timestamptz,
  p_completed_at timestamptz
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_id uuid;
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING errcode = '42501';
  END IF;

  IF NOT private.is_org_member(p_organization_id) THEN
    RAISE EXCEPTION 'Workspace membership required' USING errcode = '42501';
  END IF;

  IF nullif(btrim(p_source_name), '') IS NULL
     OR nullif(btrim(p_importer_key), '') IS NULL
     OR nullif(btrim(p_idempotency_key), '') IS NULL THEN
    RAISE EXCEPTION 'Source, importer and idempotency key are required' USING errcode = '22023';
  END IF;

  IF p_trigger_type NOT IN ('manual', 'scheduled', 'retry', 'backfill', 'system') THEN
    RAISE EXCEPTION 'Invalid trigger type' USING errcode = '22023';
  END IF;

  IF p_status NOT IN ('succeeded', 'partial', 'failed') THEN
    RAISE EXCEPTION 'Invalid terminal run status' USING errcode = '22023';
  END IF;

  IF coalesce(p_fetched_count, -1) < 0
     OR coalesce(p_candidate_count, -1) < 0
     OR coalesce(p_inserted_count, -1) < 0
     OR coalesce(p_duplicate_count, -1) < 0
     OR coalesce(p_rejected_count, -1) < 0
     OR coalesce(p_error_count, -1) < 0 THEN
    RAISE EXCEPTION 'Run counts must be non-negative' USING errcode = '22023';
  END IF;

  IF p_started_at IS NOT NULL AND p_completed_at IS NOT NULL AND p_completed_at < p_started_at THEN
    RAISE EXCEPTION 'Completion cannot precede start' USING errcode = '22023';
  END IF;

  INSERT INTO public.sector_source_runs (
    organization_id, source_name, importer_key, trigger_type, status,
    idempotency_key, fetched_count, candidate_count, inserted_count,
    duplicate_count, rejected_count, error_count, error_summary,
    result_summary, started_at, completed_at, created_by
  ) VALUES (
    p_organization_id, btrim(p_source_name), btrim(p_importer_key), p_trigger_type, p_status,
    p_idempotency_key, p_fetched_count, p_candidate_count, p_inserted_count,
    p_duplicate_count, p_rejected_count, p_error_count, nullif(left(coalesce(p_error_summary, ''), 4000), ''),
    coalesce(p_result_summary, '{}'::jsonb), p_started_at, p_completed_at, v_user_id
  )
  ON CONFLICT (organization_id, idempotency_key) DO NOTHING
  RETURNING id INTO v_id;

  IF v_id IS NULL THEN
    SELECT id INTO v_id
    FROM public.sector_source_runs
    WHERE organization_id = p_organization_id
      AND idempotency_key = p_idempotency_key;
  END IF;

  RETURN v_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.record_sector_source_run(
  uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz
) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.record_sector_source_run(
  uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz
) TO authenticated;
