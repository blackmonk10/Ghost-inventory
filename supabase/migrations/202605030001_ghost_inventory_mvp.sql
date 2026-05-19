create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  category text not null default 'Imported',
  condition text not null default 'Used',
  notes text,
  purchase_price numeric(12, 2) not null default 0,
  current_market_value numeric(12, 2) not null default 0,
  purchase_date date not null default current_date,
  image_url text not null default '',
  image_path text,
  price_history jsonb not null default '[]'::jsonb,
  source text not null default 'Manual',
  source_detail text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.valuation_snapshots (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.items(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  estimated_value numeric(12, 2) not null,
  currency text not null default 'USD',
  sample_count integer not null default 0,
  source text not null,
  checked_at timestamptz not null default now()
);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

drop trigger if exists items_set_updated_at on public.items;
create trigger items_set_updated_at
before update on public.items
for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    coalesce(new.email, ''),
    new.raw_user_meta_data ->> 'full_name'
  )
  on conflict (id) do update
  set email = excluded.email,
      full_name = coalesce(excluded.full_name, public.profiles.full_name);
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.items enable row level security;
alter table public.valuation_snapshots enable row level security;

drop policy if exists "profiles select own" on public.profiles;
create policy "profiles select own"
on public.profiles for select
using (id = auth.uid());

drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own"
on public.profiles for update
using (id = auth.uid())
with check (id = auth.uid());

drop policy if exists "items select own" on public.items;
create policy "items select own"
on public.items for select
using (user_id = auth.uid());

drop policy if exists "items insert own" on public.items;
create policy "items insert own"
on public.items for insert
with check (user_id = auth.uid());

drop policy if exists "items update own" on public.items;
create policy "items update own"
on public.items for update
using (user_id = auth.uid())
with check (user_id = auth.uid());

drop policy if exists "items delete own" on public.items;
create policy "items delete own"
on public.items for delete
using (user_id = auth.uid());

drop policy if exists "valuation snapshots select own" on public.valuation_snapshots;
create policy "valuation snapshots select own"
on public.valuation_snapshots for select
using (user_id = auth.uid());

drop policy if exists "valuation snapshots insert own" on public.valuation_snapshots;
create policy "valuation snapshots insert own"
on public.valuation_snapshots for insert
with check (user_id = auth.uid());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'item-images',
  'item-images',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "item images select own" on storage.objects;
create policy "item images select own"
on storage.objects for select
using (
  bucket_id = 'item-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "item images insert own" on storage.objects;
create policy "item images insert own"
on storage.objects for insert
with check (
  bucket_id = 'item-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "item images update own" on storage.objects;
create policy "item images update own"
on storage.objects for update
using (
  bucket_id = 'item-images'
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'item-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "item images delete own" on storage.objects;
create policy "item images delete own"
on storage.objects for delete
using (
  bucket_id = 'item-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);
