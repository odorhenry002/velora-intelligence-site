-- Velora storefront and Paystack orders. Run once in Supabase SQL Editor.
create table if not exists public.store_products (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  description text not null,
  product_type text not null check (product_type in ('service','digital')),
  amount_kobo bigint not null check (amount_kobo > 0),
  currency_code text not null default 'NGN' check (currency_code = 'NGN'),
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.store_orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  product_id uuid not null references public.store_products(id) on delete restrict,
  customer_email text not null,
  amount_kobo bigint not null check (amount_kobo > 0),
  currency_code text not null default 'NGN' check (currency_code = 'NGN'),
  paystack_reference text not null unique,
  status text not null default 'pending' check (status in ('pending','paid','failed','refunded')),
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists store_orders_user_created_idx on public.store_orders(user_id, created_at desc);
alter table public.store_products enable row level security;
alter table public.store_orders enable row level security;
drop policy if exists "published_products_public_read" on public.store_products;
create policy "published_products_public_read" on public.store_products for select to anon, authenticated using (is_published = true);
drop policy if exists "customers_read_own_orders" on public.store_orders;
create policy "customers_read_own_orders" on public.store_orders for select to authenticated using (user_id = (select auth.uid()));
revoke all on public.store_products, public.store_orders from anon, authenticated;
grant select on public.store_products to anon, authenticated;
grant select on public.store_orders to authenticated;
-- All order creation, price selection and payment-status updates happen in trusted Edge Functions.
insert into public.store_products (slug,name,description,product_type,amount_kobo,is_published) values
('business-research-report','Business Research Report','A scoped business research report with source-linked findings. Scope and delivery date are confirmed with you before work begins.','service',2500000,true),
('supplier-research-package','Supplier Research Package','Supplier discovery and comparison support, with source links and a structured shortlist. Scope and delivery date are confirmed before work begins.','service',5000000,true),
('procurement-support-package','Procurement Support Package','RFQ preparation, quotation comparison and procurement documentation support. Scope and delivery date are confirmed before work begins.','service',7500000,true),
('digital-templates','Digital Templates','A downloadable template bundle. This item stays unpublished until the files and delivery workflow are ready.','digital',500000,false),
('business-guides','Business Guides','A practical digital guide collection. This item stays unpublished until the files and delivery workflow are ready.','digital',1000000,false),
('premium-digital-toolkit','Premium Digital Toolkit','A premium digital toolkit. This item stays unpublished until the files and delivery workflow are ready.','digital',2000000,false)
on conflict (slug) do update set name=excluded.name, description=excluded.description, product_type=excluded.product_type, amount_kobo=excluded.amount_kobo, is_published=excluded.is_published, updated_at=now();
