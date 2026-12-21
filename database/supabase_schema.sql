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

-- Self-heal existing public.profiles tables that may have been created earlier
-- with missing columns or an older role check constraint.
alter table public.profiles add column if not exists email text not null default '';
alter table public.profiles add column if not exists full_name text not null default 'TrueScan User';
alter table public.profiles add column if not exists phone text default '';
alter table public.profiles add column if not exists role text not null default 'customer';
alter table public.profiles add column if not exists shop_name text default 'Personal Shopper Account';
alter table public.profiles add column if not exists location text default 'Dhaka';
alter table public.profiles add column if not exists scans_count int not null default 0;
alter table public.profiles add column if not exists reports_count int not null default 0;
alter table public.profiles add column if not exists created_at timestamptz not null default now();
alter table public.profiles add column if not exists updated_at timestamptz not null default now();

alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check check (role in ('customer', 'retailer', 'admin'));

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

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id and role in ('customer', 'retailer'));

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

  begin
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
  exception when others then
    -- Never abort auth.users signup; the Flutter client also upserts the
    -- profile row on sign-in / sign-up via fetchOrCreateProfileForUser.
    raise warning 'handle_new_user skipped profile insert for %: %', new.id, sqlerrm;
  end;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
drop trigger if exists handle_new_user_trigger on auth.users;
drop trigger if exists create_profile_on_signup on auth.users;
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

-- 5. Authoritative Real vs Fake Product Verification Registry
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  product_code text unique not null,
  product_name text not null,
  brand text not null,
  batch_code text not null,
  mfg_date text not null,
  expiry_date text not null,
  distributor_name text,
  is_authentic boolean not null,
  status text not null check (status in ('real', 'fake')),
  verification_note text,
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;

drop policy if exists "Anyone can verify products" on public.products;
create policy "Anyone can verify products"
  on public.products for select
  using (true);

drop policy if exists "Admins and retailers can manage products" on public.products;
create policy "Admins and retailers can manage products"
  on public.products for all
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'retailer')
    )
  )
  with check (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role in ('admin', 'retailer')
    )
  );

-- Seed 5 sample products (3 REAL + 2 FAKE) for live QR & Text verification
insert into public.products (
  product_code, product_name, brand, batch_code, mfg_date, expiry_date,
  distributor_name, is_authentic, status, verification_note
) values
  (
    'TS-REAL-1001',
    'Shuddho Soybean Oil 5L',
    'Shuddho Agro Ltd.',
    'SH-2026-01',
    '10 Jan 2026',
    '10 Jan 2027',
    'Dhaka North Authorized Depot',
    true,
    'real',
    'Authentic manufacturer batch verified in TrueScan Postgres registry.'
  ),
  (
    'TS-REAL-1002',
    'Dudh Bari UHT Milk 1L',
    'Dudh Bari Dairy Co.',
    'DB-2026-02',
    '05 Feb 2026',
    '05 Aug 2026',
    'Chattogram Cold Chain Hub',
    true,
    'real',
    'Authentic dairy lot verified with active cold-chain seal.'
  ),
  (
    'TS-REAL-1003',
    'FreshLeaf Premium Tea 500g',
    'Sylhet Tea Estates Ltd.',
    'FL-2026-03',
    '15 Mar 2026',
    '15 Mar 2028',
    'Sylhet Authorized Distributor',
    true,
    'real',
    'Authentic estate-packed tea batch confirmed in manufacturer registry.'
  ),
  (
    'TS-FAKE-2001',
    'Komol Beauty Cream 50g',
    'Komol Cosmetics (Flagged Counterfeit)',
    'KM-9921-FAKE',
    '02 Aug 2026',
    '02 Aug 2028',
    'Unverified Wholesale Lot',
    false,
    'fake',
    'Counterfeit batch detected: duplicate QR serial reported across multiple districts.'
  ),
  (
    'TS-FAKE-2002',
    'PureDrop Honey 250g',
    'Unverified Bottler',
    'PD-0044-FAKE',
    '12 Sep 2026',
    '12 Sep 2027',
    'Unregistered Supply Chain',
    false,
    'fake',
    'Counterfeit alert: packaging seal failed authenticity checksum.'
  )
on conflict (product_code) do update set
  product_name = excluded.product_name,
  brand = excluded.brand,
  batch_code = excluded.batch_code,
  mfg_date = excluded.mfg_date,
  expiry_date = excluded.expiry_date,
  distributor_name = excluded.distributor_name,
  is_authentic = excluded.is_authentic,
  status = excluded.status,
  verification_note = excluded.verification_note;

-- 6. IF / ELSIF / ELSE SQL Function to verify a product code in real time
create or replace function public.verify_product_code(p_code text)
returns table (
  result_status text,
  product_code text,
  product_name text,
  brand text,
  batch_code text,
  mfg_date text,
  expiry_date text,
  distributor_name text,
  verification_note text
)
language plpgsql
security definer set search_path = public
as $$
declare
  v_row public.products%rowtype;
begin
  select * into v_row
  from public.products
  where lower(public.products.product_code) = lower(trim(p_code))
  limit 1;

  if found and v_row.is_authentic = true and lower(v_row.status) = 'real' then
    return query select
      'REAL'::text,
      v_row.product_code,
      v_row.product_name,
      v_row.brand,
      v_row.batch_code,
      v_row.mfg_date,
      v_row.expiry_date,
      v_row.distributor_name,
      coalesce(v_row.verification_note, 'Authentic product verified in Supabase Postgres.');
  elsif found and (v_row.is_authentic = false or lower(v_row.status) = 'fake') then
    return query select
      'FAKE'::text,
      v_row.product_code,
      v_row.product_name,
      v_row.brand,
      v_row.batch_code,
      v_row.mfg_date,
      v_row.expiry_date,
      v_row.distributor_name,
      coalesce(v_row.verification_note, 'Counterfeit product alert detected in database.');
  else
    return query select
      'NOT_FOUND'::text,
      trim(p_code),
      'Unregistered Product'::text,
      'Unknown Manufacturer'::text,
      'UNLISTED'::text,
      '—'::text,
      '—'::text,
      null::text,
      'Code does not match any verified product in TrueScan Supabase registry.'::text;
  end if;
end;
$$;

grant execute on function public.verify_product_code(text) to anon, authenticated;

-- 7. Enable Supabase Realtime for live product & scan updates
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'products'
  ) then
    alter publication supabase_realtime add table public.products;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'scan_records'
  ) then
    alter publication supabase_realtime add table public.scan_records;
  end if;
end $$;

-- 8. Explicit API role grants for anon & authenticated clients
grant usage on schema public to anon, authenticated;
grant select on public.products to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.inventory_items to authenticated;
grant select, insert, update, delete on public.scan_records to authenticated;
grant select, insert, update, delete on public.stock_history to authenticated;

-- 9. Reload PostgREST schema cache immediately
notify pgrst, 'reload schema';

-- TrueScan MVP: additive migration only. No existing product rows are deleted.
begin;
alter table public.products add column if not exists product_details jsonb not null default '{}'::jsonb;
insert into public.products (product_code,product_name,brand,batch_code,mfg_date,expiry_date,is_authentic,status,verification_note,product_details)
values
  ('TS-DEMO-A301EC7D8C225E6F65A2', 'Junior Horlicks (500g)', 'Horlicks', 'JH26B418', '14 Feb 2026', '13 Feb 2027', true, 'real', 'Demo registry match only; not an independent authenticity certification.', '{"MRP": "BDT 550", "BSTI License / Standard": "BDS 1544 (Malted Milk Food) – CM License No: 4120/G-2026", "Health Indicator": "Fortified with 23 Vital Nutrients | Supports Growth, Brain Development & Immunity | No Added Artificial Colors", "Demo data": "Provided for demonstration only; manufacturer and BSTI claims are not independently verified."}'::jsonb),
  ('TS-DEMO-661260043311B97CEDF1', 'Nivea Lavender Body Lotion 5 in 1', 'Nivea', 'NVT60922K', '10 Apr 2026', '09 Apr 2029', true, 'real', 'Demo registry match only; not an independent authenticity certification.', '{"MRP": "BDT 1,625", "Manufacturing Company": "Nivea Thailand", "Imported From": "Thailand", "Importer": "Bengal Global Traders Ltd.", "BSTI License / Standard": "BDS 1382 (Skin Creams & Lotions) – CM License No: 8932/G-2026", "Demo data": "Provided for demonstration only; manufacturer and BSTI claims are not independently verified."}'::jsonb),
  ('TS-DEMO-6C9EE2904128817F7D20', 'Prima 2 Powder Milk (400g)', 'Prima', 'PRM2-8841C', '20 May 2026', '19 May 2028', true, 'real', 'Demo registry match only; not an independent authenticity certification.', '{"MRP": "BDT 870", "BSTI License / Standard": "BDS 1785 (Follow-up Formula for Infants) – CM License No: 5614/G-2026", "Health Indicator": "Enriched with DHA, ARA, Iron & Prebiotics | Age Group: 6–12 Months", "Demo data": "Provided for demonstration only; manufacturer and BSTI claims are not independently verified."}'::jsonb)
on conflict (product_code) do nothing;
notify pgrst, 'reload schema';
commit;
