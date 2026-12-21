-- TrueScan retailer expiry: authorized minimal privileges; existing RLS stays enabled.
grant select, insert on table public.inventory_items, public.stock_history to authenticated;
