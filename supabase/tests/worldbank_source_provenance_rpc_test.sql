begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

select ok(
  exists (
    select 1 from pg_catalog.pg_proc p
    join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'mark_worldbank_source_verified'
      and pg_catalog.pg_get_function_identity_arguments(p.oid) = 'p_notices jsonb'
  ),
  'JSONB World Bank provenance RPC exists'
);

select is(
  (select p.prosecdef from pg_catalog.pg_proc p
   join pg_catalog.pg_namespace n on n.oid = p.pronamespace
   where n.nspname='public' and p.proname='mark_worldbank_source_verified'
     and pg_catalog.pg_get_function_identity_arguments(p.oid)='p_notices jsonb'),
  true,
  'RPC executes with its tightly scoped definer privileges'
);

select ok(
  (select p.proconfig @> array['search_path=""'] from pg_catalog.pg_proc p
   join pg_catalog.pg_namespace n on n.oid=p.pronamespace
   where n.nspname='public' and p.proname='mark_worldbank_source_verified'
     and pg_catalog.pg_get_function_identity_arguments(p.oid)='p_notices jsonb'),
  'RPC pins an empty search_path'
);

select is(
  pg_catalog.has_function_privilege('anon','public.mark_worldbank_source_verified(jsonb)','EXECUTE'),
  false,
  'anon cannot execute provenance RPC'
);
select is(
  pg_catalog.has_function_privilege('authenticated','public.mark_worldbank_source_verified(jsonb)','EXECUTE'),
  false,
  'authenticated cannot execute provenance RPC'
);
select is(
  pg_catalog.has_function_privilege('service_role','public.mark_worldbank_source_verified(jsonb)','EXECUTE'),
  true,
  'service_role can execute provenance RPC'
);
select is(
  pg_catalog.has_function_privilege('service_role','public.mark_worldbank_source_verified(text[],timestamp with time zone)','EXECUTE'),
  false,
  'legacy ID-only RPC is no longer executable by service_role'
);
select is(
  public.mark_worldbank_source_verified('[]'::jsonb),
  0,
  'empty evidence batch changes no records'
);

insert into public.sector_opportunities (
  organization_id, sector, opportunity_type, title, source_name, source_url,
  evidence_excerpt, source_record_id, duplicate_key, source_verified
) values
(
  'fe577b61-ce5a-4a47-9663-32cf9a19b2d7', 'public_sector',
  'World Bank test notice', '  Test Road   Rehabilitation Procurement ',
  'World Bank Group Procurement Notice dataset',
  'https://projects.worldbank.org/en/projects-operations/procurement-detail/OP-PGTAP-EXACT',
  'pgTAP fixture', 'OP-PGTAP-EXACT', 'WB:PGTAP:EXACT', false
),
(
  'fe577b61-ce5a-4a47-9663-32cf9a19b2d7', 'public_sector',
  'World Bank test notice', 'Test Road Rehabilitation Procurement',
  'World Bank Group Procurement Notice dataset',
  'https://projects.worldbank.org/en/projects-operations/procurement-detail/OP-PGTAP-TITLE',
  'pgTAP fixture', 'OP-PGTAP-TITLE', 'WB:PGTAP:TITLE', false
),
(
  'fe577b61-ce5a-4a47-9663-32cf9a19b2d7', 'public_sector',
  'World Bank test notice', 'Test Road Rehabilitation Procurement',
  'World Bank Group Procurement Notice dataset',
  'https://example.com/OP-PGTAP-URL',
  'pgTAP fixture', 'OP-PGTAP-URL', 'WB:PGTAP:URL', false
);

select is(
  public.mark_worldbank_source_verified(
    '[
      {"id":"OP-PGTAP-EXACT","title":"Test Road Rehabilitation Procurement","source_url":"https://projects.worldbank.org/en/projects-operations/procurement-detail/OP-PGTAP-EXACT"},
      {"id":"OP-PGTAP-TITLE","title":"A different publisher title","source_url":"https://projects.worldbank.org/en/projects-operations/procurement-detail/OP-PGTAP-TITLE"},
      {"id":"OP-PGTAP-URL","title":"Test Road Rehabilitation Procurement","source_url":"https://projects.worldbank.org/en/projects-operations/procurement-detail/OP-PGTAP-URL"}
    ]'::jsonb
  ),
  1,
  'only the exact normalized title and official URL match is verified'
);

select is(
  (select source_verified from public.sector_opportunities where duplicate_key='WB:PGTAP:EXACT'),
  true,
  'normalized exact title match is verified'
);
select is(
  (select source_verified from public.sector_opportunities where duplicate_key='WB:PGTAP:TITLE'),
  false,
  'mismatched publisher title is not verified'
);
select is(
  (select source_verified from public.sector_opportunities where duplicate_key='WB:PGTAP:URL'),
  false,
  'non-official stored URL is not verified'
);
select is(
  (select eligibility_status from public.sector_opportunities where duplicate_key='WB:PGTAP:EXACT'),
  'unassessed',
  'provenance confirmation does not assert applicant eligibility'
);

select * from finish();
rollback;
