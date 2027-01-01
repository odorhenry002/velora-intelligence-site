-- Register the first official/public-data research source for the 11 sectors
-- that previously had no source registry entry. These are disabled/not-tested
-- until their current terms, endpoint, rate limits and downstream importer pass.
-- Existing organization and owner are resolved dynamically; no UUIDs are hardcoded.

do $$
declare
  v_org uuid;
  v_owner uuid;
begin
  select id,owner_id into v_org,v_owner from public.organizations
  where name='VELORA INTELLIGENCE' order by created_at limit 1;
  if v_org is null or v_owner is null then
    raise exception 'VELORA INTELLIGENCE organization owner not found';
  end if;
  insert into public.sector_source_registry
    (organization_id,sector,source_name,source_type,source_url,access_mode,terms_url,enabled,health_status,notes,created_by)
  values
    (v_org,'technology','NIST National Vulnerability Database API','official_api','https://nvd.nist.gov/developers/vulnerabilities','public_no_key','https://nvd.nist.gov/developers/vulnerabilities',false,'not_tested','Official cybersecurity vulnerability and product intelligence. Use for technology risk context and advisories; not a job, tender or supplier lead feed. Validate rate limits and API-key requirements before enabling.',v_owner),
    (v_org,'finance','World Bank Data Catalog API','official_api','https://ddh-openapi.worldbank.org/docs/index.html','public_no_key','https://datahelpdesk.worldbank.org/knowledgebase/articles/1886698-data-catalog-api',false,'not_tested','Official public development-data catalog API for finance, macroeconomic and development datasets. Research context only; not bank account access or direct lending offers.',v_owner),
    (v_org,'agriculture','FAOSTAT API','official_api','https://www.fao.org/faostat/en/docs/redoc-static.html','api_key_required','https://www.fao.org/faostat/en/docs/redoc-static.html',false,'auth_required','Official FAO food and agriculture data API. Production API documents token authentication. Use for market and commodity intelligence, not proof of available stock or buyer demand.',v_owner),
    (v_org,'healthcare','WHO Global Health Observatory OData API','official_api','https://www.who.int/data/gho/info/gho-odata-api','public_no_key','https://www.who.int/data/gho/info/gho-odata-api',false,'not_tested','Official WHO health statistics API. Research context only; not patient records, medical product registration or procurement notices.',v_owner),
    (v_org,'transport','World Bank Projects and Operations API','official_api','https://projects.worldbank.org/en/projects-operations/projects-home','public_no_key','https://datahelpdesk.worldbank.org/knowledgebase/articles/889386-developer-information-overview',false,'not_tested','Official World Bank project operations data includes transport and infrastructure projects. Verify API query and licensing before enabling; projects are not necessarily open tenders.',v_owner),
    (v_org,'maritime','UNCTADstat Data Centre','public_portal','https://unctadstat.unctad.org/datacentre/','manual',null,false,'not_tested','Official UNCTAD data portal covering maritime transport, merchant fleets, shipbuilding, freight volumes and port performance. Manual/source-linked research until an authorized documented API is established.',v_owner),
    (v_org,'manufacturing','UNIDO Statistics Portal API','official_api','https://stat.unido.org/unido-statistics-portal-api','public_no_key','https://stat.unido.org/unido-statistics-portal-api',false,'not_tested','Official UNIDO manufacturing and industrial statistics API. Market intelligence only; not supplier inventory or factory capacity verification.',v_owner),
    (v_org,'mining','USGS Mineral Resources Online Spatial Data','official_api','https://www.usgs.gov/faqs/does-usgs-have-apis','public_no_key','https://www.usgs.gov/faqs/does-usgs-have-apis',false,'not_tested','Official USGS API directory includes mineral-resource spatial data. Geological context only; not proof of mineral rights, title, assay or legal concession.',v_owner),
    (v_org,'telecoms','ITU DataHub ICT Statistics','public_portal','https://datahub.itu.int/','manual','https://www.itu.int/',false,'not_tested','Official ITU ICT statistics portal. Use for connectivity and telecom market context. Do not rely on undocumented private API endpoints; manual/public dataset access until supported API terms are confirmed.',v_owner),
    (v_org,'education','UNESCO Institute for Statistics Data API','official_api','https://databrowser.uis.unesco.org/resources','public_no_key','https://databrowser.uis.unesco.org/resources',false,'not_tested','Official UIS Data API and bulk data service for education, science and culture indicators. Research context only; not scholarship application eligibility.',v_owner),
    (v_org,'hospitality','UN Tourism Tourism Data Dashboard and Statistics Database','public_portal','https://www.untourism.int/tourism-data/un-tourism-tourism-dashboard','manual','https://www.untourism.int/tourism-statistics/tourism-statistics-database',false,'not_tested','Official UN Tourism arrivals, receipts, occupancy and accommodation statistics. Market context only; not hotel room availability or booking inventory.',v_owner)
  on conflict (organization_id,source_name,source_url) do update set
    source_type=excluded.source_type,access_mode=excluded.access_mode,terms_url=excluded.terms_url,
    enabled=false,health_status=excluded.health_status,notes=excluded.notes,updated_at=now();
end $$;
