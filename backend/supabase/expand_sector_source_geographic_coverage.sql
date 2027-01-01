-- Adds explicit country, language, licensing and refresh metadata to the sector source registry.
-- Existing rows remain unchanged in meaning: coverage is unspecified and rights are unreviewed
-- until an operator supplies evidence.

alter table public.sector_source_registry
  add column if not exists coverage_scope text not null default 'unspecified'
    check (coverage_scope in ('unspecified','global','regional','single_country','multi_country')),
  add column if not exists country_codes text[] not null default '{}'::text[]
    check (
      cardinality(country_codes) = 0
      or array_to_string(country_codes, ',') ~ '^[A-Z]{2}(,[A-Z]{2})*$'
    ),
  add column if not exists language_codes text[] not null default '{}'::text[],
  add column if not exists rights_status text not null default 'unreviewed'
    check (rights_status in ('unreviewed','open_data','permission_granted','licensed','manual_only','restricted','unknown')),
  add column if not exists permitted_fields text[] not null default '{}'::text[],
  add column if not exists refresh_interval_minutes integer
    check (refresh_interval_minutes is null or refresh_interval_minutes > 0),
  add column if not exists rate_limit_policy text;

create index if not exists sector_source_registry_country_codes_gin
  on public.sector_source_registry using gin (country_codes);

create index if not exists sector_source_registry_language_codes_gin
  on public.sector_source_registry using gin (language_codes);

create index if not exists sector_source_registry_org_coverage_scope
  on public.sector_source_registry (organization_id, coverage_scope, rights_status);

comment on column public.sector_source_registry.coverage_scope is
  'Declared geographic scope; does not itself prove source coverage.';
comment on column public.sector_source_registry.country_codes is
  'ISO 3166-1 alpha-2 country codes evidenced for this source; empty means not documented.';
comment on column public.sector_source_registry.language_codes is
  'Language tags supported by the source, preferably BCP 47; empty means not documented.';
comment on column public.sector_source_registry.rights_status is
  'Review state for reuse/automation rights; unreviewed is the safe default.';
comment on column public.sector_source_registry.permitted_fields is
  'Fields/categories explicitly permitted by the source terms or agreement.';
comment on column public.sector_source_registry.refresh_interval_minutes is
  'Planned refresh interval subject to source rate limits and terms.';
comment on column public.sector_source_registry.rate_limit_policy is
  'Documented request limits, backoff rules and operational constraints.';
