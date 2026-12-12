-- Neon PostgreSQL schema for the independent Atyab Kuwait store.
-- Reference schema. This has already been applied to the live Neon project.

create extension if not exists pgcrypto;

create table if not exists public.atyab_kw_admins (
  user_id text primary key,
  created_at timestamptz not null default now()
);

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

create or replace function public.atyab_kw_is_admin()
returns boolean
language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.atyab_kw_admins where user_id=auth.user_id()) $$;

create or replace function public.atyab_kw_is_setup_required()
returns boolean
language sql stable security definer set search_path=public
as $$ select not exists(select 1 from public.atyab_kw_admins) $$;

create or replace function public.atyab_kw_claim_first_admin()
returns boolean
language plpgsql
security definer
set search_path=public, pg_temp
as $$
declare
  caller_id text;
begin
  caller_id := auth.user_id();
  if caller_id is null then return false; end if;
  perform pg_advisory_xact_lock(hashtext('atyab_kw_first_admin'));
  if exists(select 1 from public.atyab_kw_admins) then
    return exists(select 1 from public.atyab_kw_admins where user_id=caller_id);
  end if;
  insert into public.atyab_kw_admins(user_id) values(caller_id);
  return true;
end;
$$;

revoke all on function public.atyab_kw_is_admin() from public;
revoke all on function public.atyab_kw_is_setup_required() from public;
revoke all on function public.atyab_kw_claim_first_admin() from public;
grant execute on function public.atyab_kw_is_admin() to authenticated;
grant execute on function public.atyab_kw_is_setup_required() to anonymous, authenticated;
grant execute on function public.atyab_kw_claim_first_admin() to authenticated;

alter table public.atyab_kw_admins enable row level security;
alter table public.atyab_kw_products enable row level security;
alter table public.atyab_kw_settings enable row level security;

drop policy if exists atyab_admin_self_read on public.atyab_kw_admins;
create policy atyab_admin_self_read on public.atyab_kw_admins
for select to authenticated using (user_id=auth.user_id());
drop policy if exists atyab_first_admin_bootstrap on public.atyab_kw_admins;
revoke insert on public.atyab_kw_admins from authenticated;

drop policy if exists atyab_products_public_read on public.atyab_kw_products;
create policy atyab_products_public_read on public.atyab_kw_products
for select to anonymous, authenticated
using (status='published' or (auth.user_id() is not null and public.atyab_kw_is_admin()));
drop policy if exists atyab_products_admin_write on public.atyab_kw_products;
create policy atyab_products_admin_write on public.atyab_kw_products
for all to authenticated using (public.atyab_kw_is_admin())
with check (public.atyab_kw_is_admin());

drop policy if exists atyab_settings_read on public.atyab_kw_settings;
create policy atyab_settings_read on public.atyab_kw_settings
for select to anonymous, authenticated using (true);
drop policy if exists atyab_settings_admin_write on public.atyab_kw_settings;
create policy atyab_settings_admin_write on public.atyab_kw_settings
for all to authenticated using (public.atyab_kw_is_admin())
with check (public.atyab_kw_is_admin());

insert into public.atyab_kw_settings(id) values('main') on conflict(id) do nothing;

grant usage on schema public to anonymous, authenticated;
grant select on public.atyab_kw_products, public.atyab_kw_settings to anonymous, authenticated;
grant insert, update, delete on public.atyab_kw_products to authenticated;
grant update on public.atyab_kw_settings to authenticated;
grant select on public.atyab_kw_admins to authenticated;
