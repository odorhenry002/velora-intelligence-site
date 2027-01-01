-- Canonical 17-sector catalog and live sector operating status view.
-- Apply through the Velora Supabase project. Tenant isolation uses the existing
-- private.is_org_member helper. No owner or organization identifiers are hardcoded.

create table if not exists public.sector_catalog (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  sector_key text not null check (sector_key ~ '^[a-z][a-z0-9_]{1,63}$'),
  sector_name text not null check (length(trim(sector_name)) between 2 and 100),
  operating_scope text not null,
  workspace_path text not null,
  workspace_status text not null default 'available' check (workspace_status in ('available','planned','maintenance')),
  display_order integer not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,sector_key),
  unique (organization_id,display_order)
);
alter table public.sector_catalog enable row level security;
drop policy if exists sector_catalog_select_member on public.sector_catalog;
create policy sector_catalog_select_member on public.sector_catalog for select to authenticated
using (private.is_org_member(organization_id));
drop policy if exists sector_catalog_insert_admin on public.sector_catalog;
create policy sector_catalog_insert_admin on public.sector_catalog for insert to authenticated
with check (private.is_org_member(organization_id,array['owner','admin']) and created_by=(select auth.uid()));
drop policy if exists sector_catalog_update_admin on public.sector_catalog;
create policy sector_catalog_update_admin on public.sector_catalog for update to authenticated
using (private.is_org_member(organization_id,array['owner','admin']))
with check (private.is_org_member(organization_id,array['owner','admin']));
drop policy if exists sector_catalog_delete_admin on public.sector_catalog;
create policy sector_catalog_delete_admin on public.sector_catalog for delete to authenticated
using (private.is_org_member(organization_id,array['owner','admin']));
grant select,insert,update,delete on public.sector_catalog to authenticated;

do $$
declare
  v_org uuid;
  v_owner uuid;
begin
  select id,owner_id into v_org,v_owner
  from public.organizations
  where name='VELORA INTELLIGENCE'
  order by created_at
  limit 1;
  if v_org is null or v_owner is null then
    raise exception 'VELORA INTELLIGENCE organization owner not found';
  end if;
  insert into public.sector_catalog
    (organization_id,sector_key,sector_name,operating_scope,workspace_path,workspace_status,display_order,created_by)
  select v_org,x.sector_key,x.sector_name,x.operating_scope,x.workspace_path,'available',x.display_order,v_owner
  from (values
    ('real_estate','Real estate','Property, land, leasing, development, assets, buyer and tenant mandates, valuation and due diligence.','global-real-estate-property-development-infrastructure-assets.html',1),
    ('aviation','Aviation','Aircraft, leasing, charter, cargo, airports, MRO, parts, operators and airworthiness evidence.','global-aviation-aircraft-commerce.html',2),
    ('energy','Energy','Oil, gas, power, renewables, fuels, commodities, projects, EPC, offtake and equipment.','global-energy-commodities-exchange.html',3),
    ('construction','Construction','Tenders, EPC, BOQ, contractors, materials, equipment, infrastructure and PPPs.','global-construction-infrastructure-engineering-commerce.html',4),
    ('technology','Technology','AI, software, SaaS, cloud, cybersecurity, hardware and digital transformation.','global-software-ai-platforms-enterprise-saas-commerce.html',5),
    ('finance','Finance','Banking, trade finance, leasing, investment, funding and licensed insurance partnerships.','global-financial-services-banking-insurance-investment-commerce.html',6),
    ('agriculture','Agriculture','Farms, inputs, crops, livestock, processing, storage, exports and off-take.','global-agriculture-food-livestock-agro-industrial-commerce.html',7),
    ('healthcare','Healthcare','Hospitals, pharma, medical devices, supplies, distributors and healthcare projects.','global-healthcare-pharmaceuticals-medical-supply-commerce.html',8),
    ('transport','Transport','Road, rail, fleets, trucking, vehicles, mobility, freight, routes and delivery.','global-logistics-freight-exchange.html',9),
    ('maritime','Maritime','Vessels, shipping, ports, cargo, charter, marine services and offshore support.','global-maritime-shipping-commerce.html',10),
    ('manufacturing','Manufacturing','Factories, OEMs, machinery, industrial supply, production and distributors.','global-manufacturing-industrial-supply-factory-network.html',11),
    ('mining','Mining','Minerals, mines, concessions, assay, equipment, processing and offtake.','global-mining-minerals-natural-resources-commerce.html',12),
    ('telecoms','Telecoms','Fibre, towers, carriers, connectivity, satellite, network and data centres.','global-telecom-digital-infrastructure-data-centres.html',13),
    ('education','Education','Schools, universities, EdTech, training, research, scholarships and partnerships.','global-education-training-research-knowledge-commerce.html',14),
    ('professional_services','Professional services','Consulting, legal, engineering, accounting, audit, HR, recruitment and outsourced delivery.','global-legal-professional-business-services-commerce.html',15),
    ('hospitality','Hospitality','Hotels, venues, travel, tourism, events, tickets, packages and experiences.','global-travel-tourism-ticketing-commerce.html',16),
    ('public_sector','Public sector','Government tenders, procurement, public assets, concessions, grants, PPPs and institutions.','global-government-public-sector-ppp-development-commerce.html',17)
  ) as x(sector_key,sector_name,operating_scope,workspace_path,display_order)
  on conflict (organization_id,sector_key) do update set
    sector_name=excluded.sector_name,operating_scope=excluded.operating_scope,
    workspace_path=excluded.workspace_path,workspace_status=excluded.workspace_status,
    display_order=excluded.display_order,updated_at=now();
end $$;

create or replace view public.sector_operating_status with (security_invoker=true) as
select c.organization_id,c.sector_key,c.sector_name,c.operating_scope,c.workspace_path,c.workspace_status,c.display_order,
coalesce(o.record_count,0)::bigint as opportunity_count,
coalesce(o.verified_count,0)::bigint as source_verified_count,
coalesce(s.source_count,0)::bigint as registered_source_count,
coalesce(s.enabled_count,0)::bigint as enabled_source_count,
coalesce(s.healthy_count,0)::bigint as healthy_source_count,
coalesce(s.successful_run_count,0)::bigint as successful_run_count,
s.last_success_at,
case when coalesce(s.healthy_count,0)>0 and coalesce(s.successful_run_count,0)>0 then 'ingestion_evidence_present'
when coalesce(s.enabled_count,0)>0 then 'enabled_but_run_evidence_missing'
when coalesce(s.source_count,0)>0 then 'sources_registered_not_enabled'
else 'no_source_registered' end as connector_readiness
from public.sector_catalog c
left join (
 select organization_id,sector,count(*) as record_count,count(*) filter(where source_verified) as verified_count
 from public.sector_opportunities group by organization_id,sector
) o on o.organization_id=c.organization_id and o.sector=c.sector_key
left join (
 select r.organization_id,r.sector,count(*) as source_count,
 count(*) filter(where r.enabled) as enabled_count,
 count(*) filter(where r.health_status='healthy') as healthy_count,
 count(distinct sr.id) filter(where sr.status='succeeded') as successful_run_count,
 greatest(max(r.last_success_at),max(sr.completed_at) filter(where sr.status='succeeded')) as last_success_at
 from public.sector_source_registry r
 left join public.sector_source_runs sr on sr.organization_id=r.organization_id and sr.source_name=r.source_name
 group by r.organization_id,r.sector
) s on s.organization_id=c.organization_id and s.sector=c.sector_key;
grant select on public.sector_operating_status to authenticated;
