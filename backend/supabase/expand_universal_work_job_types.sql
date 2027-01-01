-- Applied to Supabase project gecptrxvdjwdtlktmmry as migration expand_universal_work_job_types.
-- Keep this file aligned with the live automation_jobs job_type constraint.
alter table public.automation_jobs
  drop constraint if exists automation_jobs_job_type_check;

alter table public.automation_jobs
  add constraint automation_jobs_job_type_check
  check (job_type = any (array[
    'research','opportunity_screen','application_draft','proposal_draft',
    'software_build','code_review','website_build','cloud_task','cybersecurity_defensive',
    'data_analysis','document_creation','quality_assurance','client_delivery','client_follow_up',
    'reporting','other','price_comparison','deal_negotiation','supplier_sourcing',
    'real_estate_analysis','aviation_analysis','logistics_planning','compliance_review',
    'market_research','business_development','investment_screening','grant_screening',
    'procurement_bid_screening','manufacturing_sourcing','maritime_sourcing','energy_project_screening',
    'general_professional_work','writing_editing','translation_localization','graphic_design',
    'video_audio_production','data_entry_processing','data_analysis_visualization','research_synthesis',
    'virtual_assistance','customer_support','sales_support','recruitment_hr','project_management',
    'product_management','education_tutoring','training_curriculum','accounting_bookkeeping',
    'business_operations','legal_document_drafting','healthcare_administration','quality_testing',
    'marketing_content','social_media_management','ecommerce_operations','technical_support',
    'mobile_app_build','api_integration','devops_sre','database_engineering','automation_workflow',
    'architecture_engineering','construction_estimation','agriculture_operations','travel_hospitality',
    'customer_success','procurement_operations','logistics_operations','supply_chain_planning'
  ]::text[]));
