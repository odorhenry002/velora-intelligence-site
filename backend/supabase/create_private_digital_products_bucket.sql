-- Private digital product delivery bucket.
-- Applied to project gecptrxvdjwdtlktmmry on 2026-12-17.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('velora-digital-products','velora-digital-products',false,20971520,
  array['application/pdf','text/markdown','text/plain','text/csv','application/vnd.openxmlformats-officedocument.wordprocessingml.document'])
on conflict (id) do update set
  name=excluded.name,
  public=false,
  file_size_limit=excluded.file_size_limit,
  allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "Velora digital assets owner read" on storage.objects;
drop policy if exists "Velora digital assets owner upload" on storage.objects;
drop policy if exists "Velora digital assets owner update" on storage.objects;
drop policy if exists "Velora digital assets owner delete" on storage.objects;

create policy "Velora digital assets owner read"
on storage.objects for select to authenticated
using (
  bucket_id='velora-digital-products'
  and exists (
    select 1 from public.organization_members om
    join public.organizations o on o.id=om.organization_id
    where om.user_id=(select auth.uid()) and om.role='owner'
      and o.name='VELORA INTELLIGENCE'
  )
);

create policy "Velora digital assets owner upload"
on storage.objects for insert to authenticated
with check (
  bucket_id='velora-digital-products'
  and exists (
    select 1 from public.organization_members om
    join public.organizations o on o.id=om.organization_id
    where om.user_id=(select auth.uid()) and om.role='owner'
      and o.name='VELORA INTELLIGENCE'
  )
);

create policy "Velora digital assets owner update"
on storage.objects for update to authenticated
using (
  bucket_id='velora-digital-products'
  and exists (
    select 1 from public.organization_members om
    join public.organizations o on o.id=om.organization_id
    where om.user_id=(select auth.uid()) and om.role='owner'
      and o.name='VELORA INTELLIGENCE'
  )
)
with check (
  bucket_id='velora-digital-products'
  and exists (
    select 1 from public.organization_members om
    join public.organizations o on o.id=om.organization_id
    where om.user_id=(select auth.uid()) and om.role='owner'
      and o.name='VELORA INTELLIGENCE'
  )
);

create policy "Velora digital assets owner delete"
on storage.objects for delete to authenticated
using (
  bucket_id='velora-digital-products'
  and exists (
    select 1 from public.organization_members om
    join public.organizations o on o.id=om.organization_id
    where om.user_id=(select auth.uid()) and om.role='owner'
      and o.name='VELORA INTELLIGENCE'
  )
);
