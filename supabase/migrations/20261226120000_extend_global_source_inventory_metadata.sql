-- Draft migration only: extend the existing source registry; do not apply automatically.
-- This PR does not execute this migration against Supabase.
alter table public.sector_source_registry
  add column if not exists platform_family text,
  add column if not exists acquisition_channel text,
  add column if not exists isic_section_codes text[] not null default '{}',
  add column if not exists country_area_m49_codes text[] not null default '{}',
  add column if not exists official_documentation_url text,
  add column if not exists source_lifecycle_state text not null default 'discovered',
  add column if not exists policy_reviewed_at timestamptz,
  add column if not exists adapter_version text,
  add column if not exists freshness_sla_hours integer,
  add column if not exists last_record_seen_at timestamptz;

do $$
begin
  if not exists (select 1 from pg_constraint where conrelid='public.sector_source_registry'::regclass and conname='sector_source_registry_lifecycle_state_check') then
    alter table public.sector_source_registry add constraint sector_source_registry_lifecycle_state_check
    check (source_lifecycle_state in ('discovered','policy_review','documented','approved_for_integration','sandbox_tested','live_verified','degraded','blocked','retired'));
  end if;
  if not exists (select 1 from pg_constraint where conrelid='public.sector_source_registry'::regclass and conname='sector_source_registry_freshness_sla_check') then
    alter table public.sector_source_registry add constraint sector_source_registry_freshness_sla_check
    check (freshness_sla_hours is null or freshness_sla_hours > 0);
  end if;
  if not exists (select 1 from pg_constraint where conrelid='public.sector_source_registry'::regclass and conname='sector_source_registry_isic_codes_check') then
    alter table public.sector_source_registry add constraint sector_source_registry_isic_codes_check
    check (isic_section_codes <@ array['A','B','C','D','E','F','G','H','I','J','K','L','M','N','O','P','Q','R','S','T','U']::text[]);
  end if;
end $$;

create index if not exists sector_source_registry_lifecycle_idx on public.sector_source_registry (organization_id, source_lifecycle_state);
create index if not exists sector_source_registry_platform_channel_idx on public.sector_source_registry (organization_id, platform_family, acquisition_channel);

comment on column public.sector_source_registry.platform_family is 'Extensible platform family; taxonomy presence does not imply integration.';
comment on column public.sector_source_registry.acquisition_channel is 'Documented permitted intake channel.';
comment on column public.sector_source_registry.isic_section_codes is 'ISIC Rev.4 section codes A-U; retain original source sector label.';
comment on column public.sector_source_registry.country_area_m49_codes is 'UN M49 country/area codes, distinct from ISO alpha-2 country_codes.';
comment on column public.sector_source_registry.source_lifecycle_state is 'Evidence-based lifecycle; live_verified requires successful production ingestion evidence.';
comment on column public.sector_source_registry.last_record_seen_at is 'Latest observed source record timestamp, distinct from health-check time.';
