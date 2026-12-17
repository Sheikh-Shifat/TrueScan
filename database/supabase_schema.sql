-- TrueScan Supabase Schema & Row-Level Security Policies
-- Run this script once in Supabase Dashboard -> SQL Editor.

create extension if not exists pgcrypto;

-- 1. User profiles & authoritative RBAC role
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text not null,
  phone text default '',
  role text not null default 'customer' check (role in ('customer', 'retailer', 'admin')),
  shop_name text default 'Personal Shopper Account',
  location text default 'Dhaka',
  scans_count int not null default 0,
  reports_count int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "Users can read own profile" on public.profiles;
create policy "Users can read own profile"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "Users can update own profile details" on public.profiles;
create policy "Users can update own profile details"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Prevent authenticated clients from escalating their own role via REST update.
create or replace function public.prevent_role_escalation()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  if auth.uid() is not null and new.role is distinct from old.role then
    raise exception 'Role changes must be performed by an administrator';
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_prevent_role_escalation on public.profiles;
create trigger trg_prevent_role_escalation
  before update on public.profiles
  for each row execute procedure public.prevent_role_escalation();

-- Automatically provision a profile row whenever a new auth user signs up
-- (email/password or GitHub OAuth). Client metadata can only request
-- 'customer' or 'retailer'; 'admin' must be granted server-side.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  v_requested_role text;
  v_role text;
  v_full_name text;
begin
  v_requested_role := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'role'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'requested_role'), ''),
    'customer'
  );
  if v_requested_role in ('customer', 'retailer') then
    v_role := v_requested_role;
  else
    v_role := 'customer';
  end if;

  v_full_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'user_name'), ''),
    split_part(coalesce(new.email, 'User'), '@', 1)
  );

  insert into public.profiles (
    id, email, full_name, phone, role, shop_name, location
  ) values (
    new.id,
    coalesce(new.email, ''),
    v_full_name,
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'phone_number'), ''),
      nullif(trim(new.raw_user_meta_data ->> 'phone'), ''),
      ''
    ),
    v_role,
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'shop_name'), ''),
      case when v_role = 'retailer' then 'My TrueScan Store' else 'Personal Shopper Account' end
    ),
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'shop_area'), ''),
      nullif(trim(new.raw_user_meta_data ->> 'location'), ''),
      'Dhaka'
    )
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- 2. Shop inventory items
create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  brand text not null,
  category text not null default 'Grocery',
  barcode text not null,
  batch_code text not null,
  quantity int not null default 0,
  reorder_level int not null default 10,
  mfg_date_label text not null,
  expiry_date_label text not null,
  days_until_expiry int not null default 180,
  stock_status text not null default 'healthy'
    check (stock_status in ('healthy', 'lowStock', 'expiringSoon', 'expired')),
  is_suspicious boolean not null default false,
  attention_note text,
  created_at timestamptz not null default now()
);

alter table public.inventory_items enable row level security;

drop policy if exists "Owners manage own inventory" on public.inventory_items;
create policy "Owners manage own inventory"
  on public.inventory_items for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

drop policy if exists "Admins can read all inventory" on public.inventory_items;
create policy "Admins can read all inventory"
  on public.inventory_items for select
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

-- 3. Product verification & counterfeit scan records
create table if not exists public.scan_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_name text not null,
  brand text not null,
  code text not null,
  batch_code text not null,
  mfg_date text not null,
  expiry_date text not null,
  verdict text not null check (verdict in ('genuine', 'suspicious', 'notRegistered')),
  mode text not null default 'barcode' check (mode in ('barcode', 'qrCode', 'manual')),
  reported boolean not null default false,
  anomaly_note text,
  distributor_name text,
  created_at timestamptz not null default now()
);

alter table public.scan_records enable row level security;

drop policy if exists "Users manage own scan records" on public.scan_records;
create policy "Users manage own scan records"
  on public.scan_records for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Admins can review all scan records" on public.scan_records;
create policy "Admins can review all scan records"
  on public.scan_records for select
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

-- 4. Stock adjustment history
create table if not exists public.stock_history (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  product_name text not null,
  delta_label text not null,
  reason text not null,
  created_at timestamptz not null default now()
);

alter table public.stock_history enable row level security;

drop policy if exists "Owners manage own stock history" on public.stock_history;
create policy "Owners manage own stock history"
  on public.stock_history for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);
