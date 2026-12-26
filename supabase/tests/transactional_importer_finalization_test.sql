begin;
create extension if not exists pgtap with schema extensions;
select plan(16);
select is(pg_catalog.has_function_privilege('anon','public.finalize_ted_import_run(uuid,uuid,timestamp with time zone,text,integer,bigint,bigint,text,timestamp with time zone,integer,integer,integer,integer,integer,jsonb)','EXECUTE'),false,'anon cannot execute TED finalizer');
select is(pg_catalog.has_function_privilege('authenticated','public.finalize_worldbank_import_run(uuid,jsonb,integer,integer,integer,integer,integer,jsonb)','EXECUTE'),false,'authenticated cannot execute World Bank finalizer');
select is(pg_catalog.has_function_privilege('service_role','public.finalize_ted_import_run(uuid,uuid,timestamp with time zone,text,integer,bigint,bigint,text,timestamp with time zone,integer,integer,integer,integer,integer,jsonb)','EXECUTE'),true,'service_role can execute TED finalizer');
select is(pg_catalog.has_function_privilege('service_role','public.finalize_worldbank_import_run(uuid,jsonb,integer,integer,integer,integer,integer,jsonb)','EXECUTE'),true,'service_role can execute World Bank finalizer');
select is((select prosecdef from pg_proc where proname='finalize_ted_import_run'),true,'TED finalizer is SECURITY DEFINER');
select is((select prosecdef from pg_proc where proname='finalize_worldbank_import_run'),true,'World Bank finalizer is SECURITY DEFINER');
select ok((select proconfig @> array['search_path=""'] from pg_proc where proname='finalize_ted_import_run'),'TED finalizer pins empty search_path');
select ok((select proconfig @> array['search_path=""'] from pg_proc where proname='finalize_worldbank_import_run'),'World Bank finalizer pins empty search_path');
select throws_ok($$select public.finalize_ted_import_run(null,null,null,null,0,0,0,'running',null,0,0,0,0,0,'{}'::jsonb)$$,'42501','service_role is required','TED finalizer rejects non-service invocation');
select throws_ok($$select public.finalize_worldbank_import_run(null,'[]'::jsonb,0,0,0,0,0,'{}'::jsonb)$$,'42501','service_role is required','World Bank finalizer rejects non-service invocation');
select pg_catalog.set_config('request.jwt.claim.role','service_role',true);
insert into public.sector_source_registry(organization_id,source_name,source_url,enabled,rights_status,health_status)
values('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','TED Europe public procurement Search API','https://api.ted.europa.eu/v3/notices/search',true,'open_data','degraded');
insert into public.sector_source_runs(id,organization_id,source_name,importer_key,status)
values('10000000-0000-0000-0000-000000000001','fe577b61-ce5a-4a47-9663-32cf9a19b2d7','TED Europe public procurement Search API','ted','running');
insert into public.ted_iteration_state(id,organization_id,source_name,status,updated_at)
values('20000000-0000-0000-0000-000000000001','fe577b61-ce5a-4a47-9663-32cf9a19b2d7','TED Europe public procurement Search API','running','2026-12-26T10:00:00Z');
select ok((public.finalize_ted_import_run(
 '10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','2026-12-26T10:00:00Z',
 'next-token',2,20,100,'running',null,10,8,5,3,2,'{"query":"fixture"}'::jsonb)->>'idempotent')::boolean=false,'TED finalizer commits all three records');
select is((select health_status from public.sector_source_registry where source_name='TED Europe public procurement Search API'),'healthy','TED registry health committed');
select is((select iteration_next_token from public.ted_iteration_state where id='20000000-0000-0000-0000-000000000001'),'next-token','TED cursor committed');
select is((select status from public.sector_source_runs where id='10000000-0000-0000-0000-000000000001'),'succeeded','TED run marked succeeded');
select is((public.finalize_ted_import_run(
 '10000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000001','2026-12-26T10:00:00Z',
 'next-token',2,20,100,'running',null,10,8,5,3,2,'{"query":"fixture"}'::jsonb)->>'idempotent')::boolean,true,'TED finalizer retry is idempotent');
select * from finish();
rollback;
