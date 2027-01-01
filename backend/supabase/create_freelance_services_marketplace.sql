
create table if not exists public.marketplace_provider_profiles (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null unique references auth.users(id) on delete cascade,
 display_name text not null check (length(trim(display_name)) between 2 and 120),
 headline text not null check (length(trim(headline)) between 5 and 180),
 bio text,
 country text,
 timezone text,
 languages text[] not null default '{}',
 categories text[] not null default '{}',
 skills text[] not null default '{}',
 portfolio_url text,
 availability text not null default 'available' check (availability in ('available','limited','unavailable')),
 visibility text not null default 'draft' check (visibility in ('draft','published')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.marketplace_service_offerings (
 id uuid primary key default gen_random_uuid(),
 provider_user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check (length(trim(title)) between 5 and 180),
 category text not null check (length(trim(category)) between 2 and 80),
 description text not null check (length(trim(description)) between 30 and 6000),
 delivery_days integer check (delivery_days between 1 and 365),
 starting_price numeric(14,2) check (starting_price is null or starting_price >= 0),
 currency_code text not null default 'USD' check (currency_code ~ '^[A-Z]{3}$'),
 status text not null default 'draft' check (status in ('draft','published','paused')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.marketplace_project_briefs (
 id uuid primary key default gen_random_uuid(),
 buyer_user_id uuid not null references auth.users(id) on delete cascade,
 title text not null check (length(trim(title)) between 5 and 180),
 description text not null check (length(trim(description)) between 30 and 8000),
 category text not null check (length(trim(category)) between 2 and 80),
 budget_min numeric(14,2) check (budget_min is null or budget_min >= 0),
 budget_max numeric(14,2) check (budget_max is null or budget_max >= 0),
 currency_code text not null default 'USD' check (currency_code ~ '^[A-Z]{3}$'),
 deadline date,
 engagement_type text not null default 'fixed_project' check (engagement_type in ('fixed_project','hourly','retainer','remote_role','consulting')),
 status text not null default 'draft' check (status in ('draft','open','paused','closed','awarded')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check (budget_min is null or budget_max is null or budget_max >= budget_min)
);
create table if not exists public.marketplace_proposals (
 id uuid primary key default gen_random_uuid(),
 project_brief_id uuid not null references public.marketplace_project_briefs(id) on delete cascade,
 freelancer_user_id uuid not null references auth.users(id) on delete cascade,
 cover_note text not null check (length(trim(cover_note)) between 30 and 6000),
 proposed_amount numeric(14,2) check (proposed_amount is null or proposed_amount >= 0),
 currency_code text not null default 'USD' check (currency_code ~ '^[A-Z]{3}$'),
 delivery_days integer check (delivery_days is null or delivery_days between 1 and 365),
 status text not null default 'submitted' check (status in ('submitted','withdrawn','shortlisted','accepted','rejected')),
 created_at timestamptz not null default now(),
 unique(project_brief_id, freelancer_user_id)
);
create index if not exists marketplace_profiles_visibility_idx on public.marketplace_provider_profiles (visibility, updated_at desc);
create index if not exists marketplace_offerings_status_idx on public.marketplace_service_offerings (status, category, created_at desc);
create index if not exists marketplace_offerings_provider_idx on public.marketplace_service_offerings (provider_user_id, created_at desc);
create index if not exists marketplace_briefs_status_idx on public.marketplace_project_briefs (status, category, created_at desc);
create index if not exists marketplace_briefs_buyer_idx on public.marketplace_project_briefs (buyer_user_id, created_at desc);
create index if not exists marketplace_proposals_brief_idx on public.marketplace_proposals (project_brief_id, created_at desc);
create index if not exists marketplace_proposals_freelancer_idx on public.marketplace_proposals (freelancer_user_id, created_at desc);

alter table public.marketplace_provider_profiles enable row level security;
alter table public.marketplace_service_offerings enable row level security;
alter table public.marketplace_project_briefs enable row level security;
alter table public.marketplace_proposals enable row level security;

drop policy if exists marketplace_profiles_public_read on public.marketplace_provider_profiles;
create policy marketplace_profiles_public_read on public.marketplace_provider_profiles for select to anon, authenticated using (visibility = 'published' or user_id = (select auth.uid()));
drop policy if exists marketplace_profiles_owner_insert on public.marketplace_provider_profiles;
create policy marketplace_profiles_owner_insert on public.marketplace_provider_profiles for insert to authenticated with check (user_id = (select auth.uid()));
drop policy if exists marketplace_profiles_owner_update on public.marketplace_provider_profiles;
create policy marketplace_profiles_owner_update on public.marketplace_provider_profiles for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
drop policy if exists marketplace_profiles_owner_delete on public.marketplace_provider_profiles;
create policy marketplace_profiles_owner_delete on public.marketplace_provider_profiles for delete to authenticated using (user_id = (select auth.uid()));

drop policy if exists marketplace_offerings_public_read on public.marketplace_service_offerings;
create policy marketplace_offerings_public_read on public.marketplace_service_offerings for select to anon, authenticated using (status = 'published' or provider_user_id = (select auth.uid()));
drop policy if exists marketplace_offerings_owner_insert on public.marketplace_service_offerings;
create policy marketplace_offerings_owner_insert on public.marketplace_service_offerings for insert to authenticated with check (provider_user_id = (select auth.uid()));
drop policy if exists marketplace_offerings_owner_update on public.marketplace_service_offerings;
create policy marketplace_offerings_owner_update on public.marketplace_service_offerings for update to authenticated using (provider_user_id = (select auth.uid())) with check (provider_user_id = (select auth.uid()));
drop policy if exists marketplace_offerings_owner_delete on public.marketplace_service_offerings;
create policy marketplace_offerings_owner_delete on public.marketplace_service_offerings for delete to authenticated using (provider_user_id = (select auth.uid()));

drop policy if exists marketplace_briefs_public_read on public.marketplace_project_briefs;
create policy marketplace_briefs_public_read on public.marketplace_project_briefs for select to anon, authenticated using (status = 'open' or buyer_user_id = (select auth.uid()));
drop policy if exists marketplace_briefs_owner_insert on public.marketplace_project_briefs;
create policy marketplace_briefs_owner_insert on public.marketplace_project_briefs for insert to authenticated with check (buyer_user_id = (select auth.uid()));
drop policy if exists marketplace_briefs_owner_update on public.marketplace_project_briefs;
create policy marketplace_briefs_owner_update on public.marketplace_project_briefs for update to authenticated using (buyer_user_id = (select auth.uid())) with check (buyer_user_id = (select auth.uid()));
drop policy if exists marketplace_briefs_owner_delete on public.marketplace_project_briefs;
create policy marketplace_briefs_owner_delete on public.marketplace_project_briefs for delete to authenticated using (buyer_user_id = (select auth.uid()));

drop policy if exists marketplace_proposals_participant_read on public.marketplace_proposals;
create policy marketplace_proposals_participant_read on public.marketplace_proposals for select to authenticated using (freelancer_user_id = (select auth.uid()) or exists (select 1 from public.marketplace_project_briefs b where b.id = project_brief_id and b.buyer_user_id = (select auth.uid())));
drop policy if exists marketplace_proposals_freelancer_insert on public.marketplace_proposals;
create policy marketplace_proposals_freelancer_insert on public.marketplace_proposals for insert to authenticated with check (freelancer_user_id = (select auth.uid()) and exists (select 1 from public.marketplace_project_briefs b where b.id = project_brief_id and b.status = 'open' and b.buyer_user_id <> (select auth.uid())));

grant select on public.marketplace_provider_profiles, public.marketplace_service_offerings, public.marketplace_project_briefs to anon, authenticated;
grant insert, update, delete on public.marketplace_provider_profiles, public.marketplace_service_offerings, public.marketplace_project_briefs to authenticated;
grant select, insert on public.marketplace_proposals to authenticated;
