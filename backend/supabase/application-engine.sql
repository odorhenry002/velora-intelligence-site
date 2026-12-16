-- Velora Application Engine: private, organisation-scoped application pipeline.
-- Run once in the existing Supabase SQL Editor.

create table if not exists public.job_applications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  opportunity_id uuid references public.opportunities(id) on delete set null,
  created_by uuid not null default auth.uid() references auth.users(id),
  role_title text not null check (length(trim(role_title)) between 1 and 240),
  organisation text,
  country text,
  source_url text,
  status text not null default 'Queued'
    check (status in ('Queued','Screening','Preparing','Ready for review','Approval required','Submitted','Interview','Won','Rejected','Not eligible','Failed')),
  application_route text not null default 'Manual / unsupported'
    check (application_route in ('Official API','Official partner integration','Permitted browser workflow','Manual / unsupported')),
  human_reason text,
  cv_document_id uuid references public.application_documents(id) on delete set null,
  cover_letter_draft text,
  application_draft text,
  submission_reference text,
  submission_evidence_url text,
  submitted_at timestamptz,
  next_action text,
  deadline date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint job_applications_source_url_valid check (source_url is null or source_url ~* '^https?://'),
  constraint job_applications_evidence_url_valid check (submission_evidence_url is null or submission_evidence_url ~* '^https?://')
);

create index if not exists job_applications_org_status_idx
on public.job_applications(organization_id,status,created_at desc);
create index if not exists job_applications_opportunity_idx
on public.job_applications(opportunity_id);

alter table public.job_applications enable row level security;
drop policy if exists "job_applications_select_member" on public.job_applications;
create policy "job_applications_select_member"
on public.job_applications for select to authenticated
using (private.is_org_member(organization_id));
drop policy if exists "job_applications_insert_member" on public.job_applications;
create policy "job_applications_insert_member"
on public.job_applications for insert to authenticated
with check (created_by = (select auth.uid()) and private.is_org_member(organization_id));
drop policy if exists "job_applications_update_member" on public.job_applications;
create policy "job_applications_update_member"
on public.job_applications for update to authenticated
using (private.is_org_member(organization_id))
with check (private.is_org_member(organization_id));
drop policy if exists "job_applications_delete_admin" on public.job_applications;
create policy "job_applications_delete_admin"
on public.job_applications for delete to authenticated
using (private.is_org_member(organization_id,array['owner','admin']));
grant select,insert,update,delete on public.job_applications to authenticated;
