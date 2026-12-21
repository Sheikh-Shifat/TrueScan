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
