-- Velora private application vault
-- Run once in the existing Supabase SQL Editor.
-- This creates a private Storage bucket and user-owned profile/document metadata.
-- File contents remain private in Supabase Storage; never put CVs in the public GitHub repo.

create table if not exists public.application_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null,
  phone text,
  location text,
  approved_role_categories text[] not null default '{}',
  approved_countries text[] not null default '{}',
  minimum_pay_amount numeric(14,2),
  minimum_pay_currency text check (minimum_pay_currency is null or minimum_pay_currency ~ '^[A-Z]{3}$'),
  profile_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.application_profiles enable row level security;
drop policy if exists "application_profiles_select_self" on public.application_profiles;
create policy "application_profiles_select_self"
on public.application_profiles for select to authenticated
using (user_id = (select auth.uid()));
drop policy if exists "application_profiles_insert_self" on public.application_profiles;
create policy "application_profiles_insert_self"
on public.application_profiles for insert to authenticated
with check (user_id = (select auth.uid()));
drop policy if exists "application_profiles_update_self" on public.application_profiles;
create policy "application_profiles_update_self"
on public.application_profiles for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));
grant select, insert, update on public.application_profiles to authenticated;

create table if not exists public.application_documents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  document_type text not null check (document_type in ('cv','cover_letter','certificate','portfolio','other')),
  title text not null check (length(trim(title)) between 1 and 180),
  storage_path text not null unique,
  mime_type text,
  file_size_bytes bigint check (file_size_bytes is null or file_size_bytes between 1 and 20000000),
  created_at timestamptz not null default now()
);

create index if not exists application_documents_user_idx
on public.application_documents(user_id, created_at desc);

alter table public.application_documents enable row level security;
drop policy if exists "application_documents_select_self" on public.application_documents;
create policy "application_documents_select_self"
on public.application_documents for select to authenticated
using (user_id = (select auth.uid()));
drop policy if exists "application_documents_insert_self" on public.application_documents;
create policy "application_documents_insert_self"
on public.application_documents for insert to authenticated
with check (
  user_id = (select auth.uid())
  and storage_path like (select auth.uid())::text || '/%'
);
drop policy if exists "application_documents_delete_self" on public.application_documents;
create policy "application_documents_delete_self"
on public.application_documents for delete to authenticated
using (user_id = (select auth.uid()));
grant select, insert, delete on public.application_documents to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'velora-private-applications',
  'velora-private-applications',
  false,
  20000000,
  array[
    'application/pdf',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'application/msword',
    'text/plain'
  ]
)
on conflict (id) do update
set public = false,
    file_size_limit = 20000000,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "velora_private_docs_select_own" on storage.objects;
create policy "velora_private_docs_select_own"
on storage.objects for select to authenticated
using (
  bucket_id = 'velora-private-applications'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "velora_private_docs_insert_own" on storage.objects;
create policy "velora_private_docs_insert_own"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'velora-private-applications'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "velora_private_docs_update_own" on storage.objects;
create policy "velora_private_docs_update_own"
on storage.objects for update to authenticated
using (
  bucket_id = 'velora-private-applications'
  and (storage.foldername(name))[1] = (select auth.uid())::text
)
with check (
  bucket_id = 'velora-private-applications'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

drop policy if exists "velora_private_docs_delete_own" on storage.objects;
create policy "velora_private_docs_delete_own"
on storage.objects for delete to authenticated
using (
  bucket_id = 'velora-private-applications'
  and (storage.foldername(name))[1] = (select auth.uid())::text
);

-- No public read access is granted. Signed-in users can access only files
-- stored under their own auth user ID folder.
