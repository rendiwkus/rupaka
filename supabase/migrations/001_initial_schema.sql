-- ============================================================================
-- Rupaka — 001_initial_schema.sql
-- DDL 5 Tabel PostgreSQL, Constraint Aturan Bisnis, Indeks & Storage Bucket
-- Acuan: docs/SDD.md (Bagian 3.1 & 4)
-- ============================================================================

create extension if not exists pgcrypto;

-- 1. PROFILES (Akun Tunggal Peran Ganda: Kreator & Pembeli)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  username text not null unique,
  bio text not null default '',
  avatar_url text,
  qris_image_url text,
  city text,
  latitude double precision,
  longitude double precision,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. ARTWORKS (Katalog Publik)
create table if not exists public.artworks (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  description text not null,
  category text not null check (category in ('ilustrasi', 'template', 'fotografi', 'preset', 'ebook')),
  license_type text not null check (license_type in ('personal', 'commercial', 'exclusive')),
  price integer not null check (
    (license_type = 'personal' and price = 0) or
    (license_type in ('commercial', 'exclusive') and price >= 1000)
  ),
  preview_url text not null,
  status text not null default 'active' check (status in ('active', 'sold_out', 'archived')),
  city text,
  latitude double precision,
  longitude double precision,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 3. ARTWORK_ASSETS (Tautan File Asli — Dikunci RLS)
create table if not exists public.artwork_assets (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null unique references public.artworks(id) on delete cascade,
  file_url text not null,
  file_name text not null,
  file_size_bytes bigint not null default 0,
  created_at timestamptz not null default now()
);

-- 4. ORDERS (Klaim Gratis & Transaksi QRIS)
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  creator_id uuid not null references public.profiles(id) on delete cascade,
  amount integer not null check (amount >= 0),
  payment_proof_url text,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  rejection_reason text,
  license_code text unique,
  created_at timestamptz not null default now(),
  verified_at timestamptz,
  constraint orders_buyer_not_creator check (buyer_id <> creator_id),
  constraint orders_paid_requires_proof check (amount = 0 or payment_proof_url is not null),
  constraint orders_rejected_requires_reason check (
    status <> 'rejected' or (rejection_reason is not null and length(trim(rejection_reason)) >= 5)
  )
);

-- 5. REVIEWS (Verified Review — Khusus Pembeli Approved)
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  order_id uuid not null unique references public.orders(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  comment text not null check (length(trim(comment)) >= 5),
  created_at timestamptz not null default now()
);

-- Indeks Performa Query
create index if not exists idx_artworks_status_created on public.artworks(status, created_at desc);
create index if not exists idx_artworks_creator on public.artworks(creator_id);
create index if not exists idx_artworks_category_license on public.artworks(category, license_type);
create index if not exists idx_orders_buyer_status on public.orders(buyer_id, status);
create index if not exists idx_orders_creator_status on public.orders(creator_id, status);
create index if not exists idx_orders_artwork_status on public.orders(artwork_id, status);
create index if not exists idx_reviews_artwork on public.reviews(artwork_id, created_at desc);
create index if not exists idx_reviews_buyer on public.reviews(buyer_id);

-- Bucket Storage Privat `rupaka-media`
insert into storage.buckets (id, name, public, file_size_limit)
values ('rupaka-media', 'rupaka-media', false, 26214400)
on conflict (id) do nothing;
