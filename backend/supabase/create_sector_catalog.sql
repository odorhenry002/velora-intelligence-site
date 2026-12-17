-- Velora canonical 17-sector catalog and live operating status view.
-- Apply to the Velora Supabase project. The live database has already been updated.
-- Tenant isolation uses the existing private.is_org_member helper.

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

-- Seed the 17 canonical Velora sectors per organization. The live owner seed is
-- already present; add further tenant seeds through the owner onboarding flow.
insert into public.sector_catalog
(organization_id,sector_key,sector_name,operating_scope,workspace_path,workspace_status,display_order,created_by)
values
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','real_estate','Real estate','Property, land, leasing, development, assets, buyer and tenant mandates, valuation and due diligence.','global-real-estate-property-development-infrastructure-assets.html','available',1,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','aviation','Aviation','Aircraft, leasing, charter, cargo, airports, MRO, parts, operators and airworthiness evidence.','global-aviation-aircraft-commerce.html','available',2,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','energy','Energy','Oil, gas, power, renewables, fuels, commodities, projects, EPC, offtake and equipment.','global-energy-commodities-exchange.html','available',3,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','construction','Construction','Tenders, EPC, BOQ, contractors, materials, equipment, infrastructure and PPPs.','global-construction-infrastructure-engineering-commerce.html','available',4,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','technology','Technology','AI, software, SaaS, cloud, cybersecurity, hardware and digital transformation.','global-software-ai-platforms-enterprise-saas-commerce.html','available',5,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','finance','Finance','Banking, trade finance, leasing, investment, funding and licensed insurance partnerships.','global-financial-services-banking-insurance-investment-commerce.html','available',6,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','agriculture','Agriculture','Farms, inputs, crops, livestock, processing, storage, exports and off-take.','global-agriculture-food-livestock-agro-industrial-commerce.html','available',7,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','healthcare','Healthcare','Hospitals, pharma, medical devices, supplies, distributors and healthcare projects.','global-healthcare-pharmaceuticals-medical-supply-commerce.html','available',8,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','transport','Transport','Road, rail, fleets, trucking, vehicles, mobility, freight, routes and delivery.','global-logistics-freight-exchange.html','available',9,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','maritime','Maritime','Vessels, shipping, ports, cargo, charter, marine services and offshore support.','global-maritime-shipping-commerce.html','available',10,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','manufacturing','Manufacturing','Factories, OEMs, machinery, industrial supply, production and distributors.','global-manufacturing-industrial-supply-factory-network.html','available',11,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','mining','Mining','Minerals, mines, concessions, assay, equipment, processing and offtake.','global-mining-minerals-natural-resources-commerce.html','available',12,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','telecoms','Telecoms','Fibre, towers, carriers, connectivity, satellite, network and data centres.','global-telecom-digital-infrastructure-data-centres.html','available',13,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','education','Education','Schools, universities, EdTech, training, research, scholarships and partnerships.','global-education-training-research-knowledge-commerce.html','available',14,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','professional_services','Professional services','Consulting, legal, engineering, accounting, audit, HR, recruitment and outsourced delivery.','global-legal-professional-business-services-commerce.html','available',15,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','hospitality','Hospitality','Hotels, venues, travel, tourism, events, tickets, packages and experiences.','global-travel-tourism-ticketing-commerce.html','available',16,'b07f388c-71a4-42d4-9656-71167f21a8fc'),
('fe577b61-ce5a-4a47-9663-32cf9a19b2d7','public_sector','Public sector','Government tenders, procurement, public assets, concessions, grants, PPPs and institutions.','global-government-public-sector-ppp-development-commerce.html','available',17,'b07f388c-71a4-42d4-9656-71167f21a8fc')
on conflict (organization_id,sector_key) do update set
sector_name=excluded.sector_name,operating_scope=excluded.operating_scope,workspace_path=excluded.workspace_path,
workspace_status=excluded.workspace_status,display_order=excluded.display_order,updated_at=now();

create or replace view public.sector_operating_status with (security_invoker=true) as
select c.organization_id,c.sector_key,c.sector_name,c.operating_scope,c.workspace_path,c.workspace_status,c.display_order,
coalesce(o.record_count,0)::bigint as opportunity_count,
coalesce(o.verified_count,0)::bigint as source_verified_count,
coalesce(s.source_count,0)::bigint as registered_source_count,
coalesce(s.enabled_count,0)::bigint as enabled_source_count,
coalesce(s.healthy_count,0)::bigint as healthy_source_count,
coalesce(s.successful_run_count,0)::bigint as successful_run_count,s.last_success_at,
case when coalesce(s.healthy_count,0)>0 and coalesce(s.successful_run_count,0)>0 then 'ingestion_evidence_present'
when coalesce(s.enabled_count,0)>0 then 'enabled_but_run_evidence_missing'
when coalesce(s.source_count,0)>0 then 'sources_registered_not_enabled'
else 'no_source_registered' end as connector_readiness
from public.sector_catalog c
left join (select organization_id,sector,count(*) as record_count,count(*) filter(where source_verified) as verified_count from public.sector_opportunities group by organization_id,sector) o
on o.organization_id=c.organization_id and o.sector=c.sector_key
left join (select r.organization_id,r.sector,count(*) as source_count,count(*) filter(where r.enabled) as enabled_count,
count(*) filter(where r.health_status='healthy') as healthy_count,
count(distinct sr.id) filter(where sr.status='succeeded') as successful_run_count,max(r.last_success_at) as last_success_at
from public.sector_source_registry r left join public.sector_source_runs sr on sr.source_registry_id=r.id
group by r.organization_id,r.sector) s on s.organization_id=c.organization_id and s.sector=c.sector_key;
grant select on public.sector_operating_status to authenticated;
