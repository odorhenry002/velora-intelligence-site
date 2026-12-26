\set ON_ERROR_STOP on
-- Disposable PostgreSQL 17 harness for the provider-confirmed revenue migration.
-- Never point this script at production.

create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;

create schema auth;
create schema private;
create extension if not exists pgcrypto;

create table auth.users (id uuid primary key);
create function auth.role() returns text language sql stable as $$
  select nullif(current_setting('request.jwt.claim.role', true), '')
$$;
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;

create table public.organizations (
  id uuid primary key,
  name text not null,
  owner_id uuid not null references auth.users(id)
);
create table public.organization_members (
  organization_id uuid not null references public.organizations(id),
  user_id uuid not null references auth.users(id),
  role text not null,
  primary key (organization_id,user_id)
);
create function private.is_org_member(p_org_id uuid, p_roles text[] default null)
returns boolean language sql stable security definer set search_path = '' as $fn$
  select exists (
    select 1 from public.organization_members m
    where m.organization_id = p_org_id
      and m.user_id = (select auth.uid())
      and (p_roles is null or m.role = any(p_roles))
  );
$fn$;

create table public.client_portal_access (
  organization_id uuid not null,
  client_id uuid not null,
  user_id uuid not null,
  enabled boolean not null default true
);
create table public.global_revenue_ledger (
  id uuid primary key,
  organization_id uuid not null references public.organizations(id),
  created_by uuid references auth.users(id),
  client_id uuid,
  entry_type text not null,
  status text not null,
  title text not null default 'Test receipt',
  amount numeric(18,2) not null default 10,
  currency_code text not null default 'NGN',
  payment_reference text,
  store_order_id uuid,
  evidence_notes text,
  verified_at timestamptz,
  verified_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);
create table public.invoice_payment_allocations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  invoice_entry_id uuid not null references public.global_revenue_ledger(id),
  receipt_entry_id uuid not null references public.global_revenue_ledger(id),
  amount numeric(18,2) not null,
  created_at timestamptz not null default now()
);
create function public.validate_invoice_payment_allocation()
returns trigger language plpgsql set search_path = '' as $function$
begin
  return new;
end;
$function$;
create trigger validate_invoice_payment_allocation
before insert or update on public.invoice_payment_allocations
for each row execute function public.validate_invoice_payment_allocation();

create function public.guard_global_revenue_verification()
returns trigger language plpgsql set search_path = '' as $fn$
begin
  if new.status = 'verified' then
    if not private.is_org_member(new.organization_id, array['owner','admin']) then
      raise exception 'Only workspace owners or admins can verify revenue entries.';
    end if;
    new.verified_at := now();
    new.verified_by := auth.uid();
  else
    new.verified_at := null;
    new.verified_by := null;
  end if;
  new.updated_at := now();
  return new;
end;
$fn$;
create trigger guard_global_revenue_verification
before insert or update on public.global_revenue_ledger
for each row execute function public.guard_global_revenue_verification();

create function public.guard_allocated_ledger_changes()
returns trigger language plpgsql set search_path = '' as $fn$
begin
  if exists (
    select 1 from public.invoice_payment_allocations a
    where a.organization_id = old.organization_id
      and a.receipt_entry_id = old.id
  ) and old.entry_type = 'receipt' and new.status <> 'verified' then
    raise exception 'Cannot unverify a receipt after it has been allocated';
  end if;
  return new;
end;
$fn$;
create trigger guard_allocated_ledger_changes
before update on public.global_revenue_ledger
for each row execute function public.guard_allocated_ledger_changes();

alter table public.global_revenue_ledger enable row level security;
create policy global_revenue_ledger_select_member
on public.global_revenue_ledger for select to authenticated
using (
  private.is_org_member(organization_id)
  or (
    entry_type = 'receipt' and status = 'verified' and client_id is not null
    and exists (
      select 1 from public.client_portal_access a
      where a.organization_id = global_revenue_ledger.organization_id
        and a.client_id = global_revenue_ledger.client_id
        and a.user_id = (select auth.uid())
        and a.enabled = true
    )
  )
);
create policy global_revenue_ledger_insert_member
on public.global_revenue_ledger for insert to authenticated
with check (private.is_org_member(organization_id) and created_by = (select auth.uid()));
create policy global_revenue_ledger_update_member
on public.global_revenue_ledger for update to authenticated
using (private.is_org_member(organization_id))
with check (private.is_org_member(organization_id));

grant usage on schema auth, private, public to authenticated, service_role;
grant execute on function auth.role() to authenticated, service_role;
grant execute on function auth.uid() to authenticated;
grant execute on function private.is_org_member(uuid,text[]) to authenticated;
grant select,insert,update on public.global_revenue_ledger to authenticated, service_role;
grant select on public.client_portal_access to authenticated;
grant select,insert,update on public.invoice_payment_allocations to authenticated, service_role;

insert into auth.users(id) values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb');
insert into public.organizations(id,name,owner_id) values
  ('11111111-1111-4111-8111-111111111111','VELORA INTELLIGENCE','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
insert into public.organization_members(organization_id,user_id,role) values
  ('11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','owner');
insert into public.client_portal_access(organization_id,client_id,user_id,enabled) values
  ('11111111-1111-4111-8111-111111111111','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',true);

-- Seed three legacy receipts as an owner before applying the new guard:
-- an invalid unallocated manual receipt, an allocated invalid receipt, and
-- a valid provider-confirmed receipt.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
insert into public.global_revenue_ledger(id,organization_id,created_by,client_id,entry_type,status,evidence_notes)
values
 ('22222222-2222-4222-8222-222222222221','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','receipt','verified','Owner manually checked; no provider response'),
 ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','receipt','verified','Allocated manual receipt; no provider response'),
 ('22222222-2222-4222-8222-222222222223','11111111-1111-4111-8111-111111111111','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','receipt','verified',
  '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"live","transaction_id":12345}');
reset role;
insert into public.global_revenue_ledger(id,organization_id,created_by,client_id,entry_type,status,title,amount,currency_code)
values ('22222222-2222-4222-8222-222222222224','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
  'invoice','issued','Test invoice',100,'NGN');
insert into public.invoice_payment_allocations(organization_id,invoice_entry_id,receipt_entry_id,amount)
values ('11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222224',
  '22222222-2222-4222-8222-222222222222',10);

-- Apply the candidate migration against the disposable production-shaped schema.
\i supabase/migrations/20261226170000_require_provider_confirmed_revenue_receipts.sql

do $$
begin
  if (select status from public.global_revenue_ledger where id='22222222-2222-4222-8222-222222222221') <> 'reported' then
    raise exception 'FAIL: unallocated manual receipt was not demoted to reported';
  end if;
  if (select status from public.global_revenue_ledger where id='22222222-2222-4222-8222-222222222222') <> 'verified' then
    raise exception 'FAIL: allocated legacy receipt was unexpectedly changed';
  end if;
  if (select status from public.global_revenue_ledger where id='22222222-2222-4222-8222-222222222223') <> 'verified' then
    raise exception 'FAIL: valid live provider receipt was demoted';
  end if;
end $$;

-- Workspace owners cannot manually create or promote a verified receipt.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',false);
do $owner_checks$
begin
  begin
    insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes)
    values ('33333333-3333-4333-8333-333333333331','11111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
      '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"live","transaction_id":12346}');
    raise exception 'FAIL: owner inserted a verified receipt';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Receipt verification requires server-to-server provider confirmation%' then raise; end if;
  end;

  begin
    update public.global_revenue_ledger set status='verified'
    where id='22222222-2222-4222-8222-222222222221';
    raise exception 'FAIL: owner promoted a reported receipt';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Receipt verification requires server-to-server provider confirmation%' then raise; end if;
  end;

  begin
    update public.global_revenue_ledger set title='edited verified receipt'
    where id='22222222-2222-4222-8222-222222222223';
    raise exception 'FAIL: owner edited a provider-confirmed receipt';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Provider-confirmed receipts are immutable; use a separate reversal or adjustment entry.%' then raise; end if;
  end;
end $owner_checks$;

-- New invoice allocations must reject legacy/manual receipts, but accept a
-- provider-confirmed receipt. The old allocated manual row above is preserved.
do $allocation_guard$
begin
  begin
    insert into public.invoice_payment_allocations(organization_id,invoice_entry_id,receipt_entry_id,amount)
    values ('11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222224',
      '22222222-2222-4222-8222-222222222221',5);
    raise exception 'FAIL: unverified manual receipt was allocated';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Only provider-confirmed receipts can be allocated%' then raise; end if;
  end;
  insert into public.invoice_payment_allocations(organization_id,invoice_entry_id,receipt_entry_id,amount)
  values ('11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222224',
    '22222222-2222-4222-8222-222222222223',5);
  begin
    update public.invoice_payment_allocations
    set receipt_entry_id='22222222-2222-4222-8222-222222222221'
    where receipt_entry_id='22222222-2222-4222-8222-222222222223' and amount=5;
    raise exception 'FAIL: provider allocation was reassigned to a manual receipt';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Only provider-confirmed receipts can be allocated%' then raise; end if;
  end;
end $allocation_guard$;
reset role;

-- Trusted service-role writes pass only with complete live Paystack evidence.
set role service_role;
select set_config('request.jwt.claim.role','service_role',false);
insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes,verified_by)
values ('33333333-3333-4333-8333-333333333332','11111111-1111-4111-8111-111111111111',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
  '{"provider":"Paystack","verification":"owner_reconciliation_server_to_server_success","paystack_domain":"live","transaction_id":12347}',
  'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa');
do $verified_by$
begin
  if (select verified_by from public.global_revenue_ledger where id='33333333-3333-4333-8333-333333333332') <> 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' then
    raise exception 'FAIL: owner reconciliation actor was not preserved by the verification trigger';
  end if;
end $verified_by$;
do $service_role_checks$
begin
  begin
    update public.global_revenue_ledger set title='service role attempted edit'
    where id='33333333-3333-4333-8333-333333333332';
    raise exception 'FAIL: service role edited a provider-confirmed receipt';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Provider-confirmed receipts are immutable%' then raise; end if;
  end;
  begin
    insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes)
    values ('33333333-3333-4333-8333-333333333333','11111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
      '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"test","transaction_id":12348}');
    raise exception 'FAIL: test-domain payment was accepted as verified revenue';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Verified receipts require a successful live Paystack%' then raise; end if;
  end;
  begin
    insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes)
    values ('33333333-3333-4333-8333-333333333334','11111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
      '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"live"}');
    raise exception 'FAIL: receipt without transaction ID was accepted';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Verified receipts require a successful live Paystack%' then raise; end if;
  end;
  begin
    insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes)
    values ('33333333-3333-4333-8333-333333333335','11111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
      '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"live","transaction_id":"not-a-number"}');
    raise exception 'FAIL: nonnumeric transaction ID was accepted';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Verified receipts require a successful live Paystack%' then raise; end if;
  end;
  begin
    insert into public.global_revenue_ledger(id,organization_id,created_by,entry_type,status,evidence_notes)
    values ('33333333-3333-4333-8333-333333333336','11111111-1111-4111-8111-111111111111',
      'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','receipt','verified',
      '{"provider":"Paystack","verification":"server_to_server_success","paystack_domain":"live","transaction_id":0}');
    raise exception 'FAIL: zero transaction ID was accepted';
  exception when others then
    if sqlerrm like 'FAIL:%' then raise; end if;
    if sqlerrm not like 'Verified receipts require a successful live Paystack%' then raise; end if;
  end;
end $service_role_checks$;
reset role;

-- Customer portal sees only the live provider-backed receipt, not manual or
-- allocated legacy receipts that happen to retain the old verified status.
set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',false);
do $$
declare visible_receipts integer;
begin
  select count(*) into visible_receipts
  from public.global_revenue_ledger
  where id in (
    '22222222-2222-4222-8222-222222222221',
    '22222222-2222-4222-8222-222222222222',
    '22222222-2222-4222-8222-222222222223'
  );
  if visible_receipts <> 1 then
    raise exception 'FAIL: customer portal exposed % legacy receipts; expected only the provider-confirmed receipt', visible_receipts;
  end if;
end $$;
reset role;

select 'PASS: provider receipt guard, owner restrictions, service-role live evidence, legacy demotion, allocation preservation, and customer portal RLS' as result;
