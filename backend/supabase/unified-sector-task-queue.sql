-- Applied migration: unified_sector_task_queue
-- Adds sector and opportunity linkage to the existing automation queue.
alter table public.automation_jobs
  add column if not exists sector text,
  add column if not exists source_opportunity_id uuid references public.sector_opportunities(id) on delete set null,
  add column if not exists task_family text;

alter table public.automation_jobs
  drop constraint if exists automation_jobs_job_type_check;
alter table public.automation_jobs
  add constraint automation_jobs_job_type_check check (job_type = any (array[
    'research','opportunity_screen','application_draft','proposal_draft','software_build','code_review',
    'website_build','cloud_task','cybersecurity_defensive','data_analysis','document_creation',
    'quality_assurance','client_delivery','client_follow_up','reporting','other','price_comparison',
    'deal_negotiation','supplier_sourcing','real_estate_analysis','aviation_analysis',
    'logistics_planning','compliance_review','market_research','business_development',
    'investment_screening','grant_screening','procurement_bid_screening','manufacturing_sourcing',
    'maritime_sourcing','energy_project_screening'
  ]::text[]));

alter table public.automation_jobs
  drop constraint if exists automation_jobs_sector_check;
alter table public.automation_jobs
  add constraint automation_jobs_sector_check check (
    sector is null or sector = any (array[
      'real_estate','aviation','energy','construction','technology','finance','agriculture',
      'healthcare','transport','maritime','manufacturing','mining','telecoms','education',
      'professional_services','hospitality','public_sector'
    ]::text[])
  );

create index if not exists automation_jobs_org_sector_status_idx
  on public.automation_jobs (organization_id, sector, status, available_at);
create index if not exists automation_jobs_source_opportunity_idx
  on public.automation_jobs (source_opportunity_id) where source_opportunity_id is not null;
