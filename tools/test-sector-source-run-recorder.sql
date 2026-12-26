\set ON_ERROR_STOP on
-- Disposable PostgreSQL 17 harness. Never run against production.
DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN; END IF;
END;
$roles$;

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA auth;
CREATE SCHEMA private;
CREATE TABLE auth.users(id uuid primary key);
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
  SELECT nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
CREATE TABLE public.organizations(id uuid primary key, name text not null);
CREATE TABLE public.organization_members(
  organization_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id),
  role text not null,
  primary key(organization_id,user_id)
);
CREATE FUNCTION private.is_org_member(p_organization_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.organization_members m
    WHERE m.organization_id = p_organization_id
      AND m.user_id = (SELECT auth.uid())
  )
$$;
CREATE TABLE public.sector_source_runs(
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id),
  source_name text not null,
  importer_key text not null,
  trigger_type text not null,
  status text not null,
  idempotency_key text not null,
  fetched_count integer not null,
  candidate_count integer not null,
  inserted_count integer not null,
  duplicate_count integer not null,
  rejected_count integer not null,
  error_count integer not null,
  error_summary text,
  result_summary jsonb not null default '{}'::jsonb,
  started_at timestamptz,
  completed_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  unique(organization_id,idempotency_key)
);

INSERT INTO auth.users(id) VALUES
 ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
 ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
INSERT INTO public.organizations(id,name) VALUES
 ('11111111-1111-4111-8111-111111111111','VELORA INTELLIGENCE');
INSERT INTO public.organization_members(organization_id,user_id,role) VALUES
 ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','owner');

GRANT USAGE ON SCHEMA auth,private,public TO authenticated;
GRANT EXECUTE ON FUNCTION auth.uid() TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_org_member(uuid) TO authenticated;

\i supabase/migrations/20261224232900_add_secure_sector_source_run_recorder.sql

DO $acl$
BEGIN
  IF has_function_privilege('public','public.record_sector_source_run(uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz)','execute')
     OR has_function_privilege('anon','public.record_sector_source_run(uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz)','execute')
     OR has_function_privilege('service_role','public.record_sector_source_run(uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz)','execute')
     OR NOT has_function_privilege('authenticated','public.record_sector_source_run(uuid,text,text,text,text,text,integer,integer,integer,integer,integer,integer,text,jsonb,timestamptz,timestamptz)','execute') THEN
    RAISE EXCEPTION 'FAIL: source-run recorder execution grants are not least privilege';
  END IF;
END;
$acl$;

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
CREATE TEMP TABLE source_run_ids(id uuid);
INSERT INTO source_run_ids
SELECT public.record_sector_source_run(
 '11111111-1111-4111-8111-111111111111','Jobicy + Himalayas','remote_work','scheduled','succeeded',
 'idempotency-1',70,70,11,59,0,0,NULL,'{"feeds":["Jobicy","Himalayas"]}'::jsonb,
 '2026-12-26T01:00:00Z','2026-12-26T01:00:04Z'
);
INSERT INTO source_run_ids
SELECT public.record_sector_source_run(
 '11111111-1111-4111-8111-111111111111','Jobicy + Himalayas','remote_work','scheduled','succeeded',
 'idempotency-1',70,70,11,59,0,0,NULL,'{"feeds":["Jobicy","Himalayas"]}'::jsonb,
 '2026-12-26T01:00:00Z','2026-12-26T01:00:04Z'
);
RESET ROLE;
DO $assert$
DECLARE n integer; a uuid; b uuid;
BEGIN
  SELECT count(*),min(id::text)::uuid,max(id::text)::uuid INTO n,a,b FROM source_run_ids;
  IF n <> 2 OR a IS DISTINCT FROM b THEN RAISE EXCEPTION 'FAIL: idempotent replay did not return the original run ID'; END IF;
  IF (SELECT count(*) FROM public.sector_source_runs) <> 1 THEN RAISE EXCEPTION 'FAIL: idempotent replay inserted duplicate rows'; END IF;
  IF (SELECT created_by FROM public.sector_source_runs LIMIT 1) <> 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'::uuid THEN
    RAISE EXCEPTION 'FAIL: created_by was not bound to authenticated caller';
  END IF;
END;
$assert$;

SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
DO $invalid$
BEGIN
  BEGIN
    PERFORM public.record_sector_source_run('11111111-1111-4111-8111-111111111111','Bad','remote_work','scheduled','unknown','bad-status',1,1,1,0,0,0,NULL,'{}','2026-12-26','2026-12-26');
    RAISE EXCEPTION 'FAIL: invalid status was accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL; END;
  BEGIN
    PERFORM public.record_sector_source_run('11111111-1111-4111-8111-111111111111','Bad','remote_work','scheduled','succeeded','negative',-1,1,1,0,0,0,NULL,'{}','2026-12-26','2026-12-26');
    RAISE EXCEPTION 'FAIL: negative counts were accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL; END;
  BEGIN
    PERFORM public.record_sector_source_run('11111111-1111-4111-8111-111111111111','Bad','remote_work','scheduled','succeeded','bad-time',1,1,1,0,0,0,NULL,'{}','2026-12-26T02:00:00Z','2026-12-26T01:00:00Z');
    RAISE EXCEPTION 'FAIL: completion before start was accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL; END;
END;
$invalid$;

RESET ROLE;
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
DO $membership$
BEGIN
  BEGIN
    PERFORM public.record_sector_source_run('11111111-1111-4111-8111-111111111111','Unauthorized','remote_work','manual','succeeded','not-member',0,0,0,0,0,0,NULL,'{}',now(),now());
    RAISE EXCEPTION 'FAIL: non-member was able to create a source run';
  EXCEPTION WHEN SQLSTATE '42501' THEN NULL; END;
END;
$membership$;
RESET ROLE;

SELECT 'PASS: source-run recorder grants, membership guard, validation, authenticated attribution and idempotency' AS result;
