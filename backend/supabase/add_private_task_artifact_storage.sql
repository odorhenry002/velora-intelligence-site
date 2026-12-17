-- Private, workspace-scoped downloadable outputs for Universal Workbench tasks.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('velora-task-artifacts', 'velora-task-artifacts', false, 1048576, array['text/markdown','text/plain'])
on conflict (id) do update
set public = false, file_size_limit = 1048576, allowed_mime_types = array['text/markdown','text/plain'];

create table public.automation_job_artifacts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  job_id uuid not null references public.automation_jobs(id) on delete cascade,
  object_path text not null unique,
  file_name text not null,
  mime_type text not null default 'text/markdown',
  byte_size integer not null check (byte_size > 0 and byte_size <= 1048576),
  generated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint automation_job_artifacts_one_per_job unique (job_id)
);

create index automation_job_artifacts_org_created_idx
on public.automation_job_artifacts (organization_id, created_at desc);

alter table public.automation_job_artifacts enable row level security;
grant select on public.automation_job_artifacts to authenticated;
-- The Edge Function uses the service role to create artifact metadata after private uploads.
grant select, insert, update on public.automation_job_artifacts to service_role;

create policy automation_job_artifacts_select_member
on public.automation_job_artifacts
for select to authenticated
using (private.is_org_member(organization_id));

create policy velora_task_artifacts_select_org_member
on storage.objects
for select to authenticated
using (
  bucket_id = 'velora-task-artifacts'
  and (storage.foldername(name))[1] is not null
  and private.is_org_member(((storage.foldername(name))[1])::uuid)
);
