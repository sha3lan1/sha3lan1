-- قاعدة مستقلة بالكامل لمتجر أطياب الكويت.
-- شغّل هذا الملف داخل مشروع Supabase مخصص لأطياب الكويت فقط.

create extension if not exists pgcrypto;

create table if not exists public.atyab_kw_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.atyab_kw_is_setup_required()
returns boolean
language sql stable security definer set search_path = public
as $$
  select not exists (select 1 from public.atyab_kw_admins);
$$;

create or replace function public.atyab_kw_is_admin()
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.atyab_kw_admins a
    where a.user_id = (select auth.uid())
  );
$$;

revoke all on function public.atyab_kw_is_setup_required() from public;
revoke all on function public.atyab_kw_is_admin() from public;
grant execute on function public.atyab_kw_is_setup_required() to anon, authenticated;
grant execute on function public.atyab_kw_is_admin() to anon, authenticated;

create table if not exists public.atyab_kw_products (
  id uuid primary key default gen_random_uuid(),
  name_ar text not null,
  description_short text,
  description text,
  price_kwd numeric(10,3) check (price_kwd is null or price_kwd >= 0),
  size text,
  category text,
  image_url text,
  original_image_url text,
  image_mode text not null default 'original',
  status text not null default 'draft' check (status in ('draft','published')),
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.atyab_kw_settings (
  id text primary key default 'main',
  whatsapp_number text not null default '',
  theme_json jsonb not null default '{"forest":"#523a27","forestDeep":"#2f2117","forestSoft":"#795b3d","paper":"#f6f0e6","paperDeep":"#e9dece","copper":"#b18b54","copperLight":"#d8bd8b","ink":"#372a1f","sage":"#e7dccb"}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.atyab_kw_admins enable row level security;
alter table public.atyab_kw_products enable row level security;
alter table public.atyab_kw_settings enable row level security;

drop policy if exists "atyab admin select self" on public.atyab_kw_admins;
drop policy if exists "atyab first admin bootstrap" on public.atyab_kw_admins;
create policy "atyab admin select self" on public.atyab_kw_admins
for select to authenticated using (user_id = (select auth.uid()));
create policy "atyab first admin bootstrap" on public.atyab_kw_admins
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and public.atyab_kw_is_setup_required()
);

drop policy if exists "atyab public read products" on public.atyab_kw_products;
drop policy if exists "atyab admins insert products" on public.atyab_kw_products;
drop policy if exists "atyab admins update products" on public.atyab_kw_products;
drop policy if exists "atyab admins delete products" on public.atyab_kw_products;
create policy "atyab public read products" on public.atyab_kw_products
for select to anon, authenticated
using (status = 'published' or public.atyab_kw_is_admin());
create policy "atyab admins insert products" on public.atyab_kw_products
for insert to authenticated with check (public.atyab_kw_is_admin());
create policy "atyab admins update products" on public.atyab_kw_products
for update to authenticated using (public.atyab_kw_is_admin())
with check (public.atyab_kw_is_admin());
create policy "atyab admins delete products" on public.atyab_kw_products
for delete to authenticated using (public.atyab_kw_is_admin());

drop policy if exists "atyab public read settings" on public.atyab_kw_settings;
drop policy if exists "atyab admins insert settings" on public.atyab_kw_settings;
drop policy if exists "atyab admins update settings" on public.atyab_kw_settings;
create policy "atyab public read settings" on public.atyab_kw_settings
for select to anon, authenticated using (true);
create policy "atyab admins insert settings" on public.atyab_kw_settings
for insert to authenticated with check (public.atyab_kw_is_admin());
create policy "atyab admins update settings" on public.atyab_kw_settings
for update to authenticated using (public.atyab_kw_is_admin())
with check (public.atyab_kw_is_admin());

insert into public.atyab_kw_settings (id) values ('main')
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('atyab-kw-product-images', 'atyab-kw-product-images', true)
on conflict (id) do nothing;

drop policy if exists "atyab public view product images" on storage.objects;
drop policy if exists "atyab admins upload product images" on storage.objects;
drop policy if exists "atyab admins update product images" on storage.objects;
drop policy if exists "atyab admins delete product images" on storage.objects;
create policy "atyab public view product images" on storage.objects
for select to anon, authenticated using (bucket_id = 'atyab-kw-product-images');
create policy "atyab admins upload product images" on storage.objects
for insert to authenticated
with check (bucket_id = 'atyab-kw-product-images' and public.atyab_kw_is_admin());
create policy "atyab admins update product images" on storage.objects
for update to authenticated
using (bucket_id = 'atyab-kw-product-images' and public.atyab_kw_is_admin())
with check (bucket_id = 'atyab-kw-product-images' and public.atyab_kw_is_admin());
create policy "atyab admins delete product images" on storage.objects
for delete to authenticated
using (bucket_id = 'atyab-kw-product-images' and public.atyab_kw_is_admin());

grant usage on schema public to anon, authenticated;
grant select on public.atyab_kw_products to anon, authenticated;
grant insert, update, delete on public.atyab_kw_products to authenticated;
grant select on public.atyab_kw_settings to anon, authenticated;
grant insert, update, delete on public.atyab_kw_settings to authenticated;

insert into public.atyab_kw_products
(name_ar, description_short, description, price_kwd, size, category, image_url, status, sort_order)
select 'PRESTIGE', '100 مل', 'عطر من مجموعة أطياب الكويت.', null, '100 مل', 'عطور', 'assets/prestige.webp', 'published', 1
where not exists (select 1 from public.atyab_kw_products where name_ar = 'PRESTIGE');

insert into public.atyab_kw_products
(name_ar, description_short, description, price_kwd, size, category, image_url, status, sort_order)
select 'العطر الثاني', '100 مل', 'عطر من مجموعة أطياب الكويت.', null, '100 مل', 'عطور', 'assets/perfume-clear.webp', 'published', 2
where not exists (select 1 from public.atyab_kw_products where name_ar = 'العطر الثاني');
