# System Design Document (SDD) — Rupaka

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Versi:** 1.0
- **Tanggal:** 16 Desember 2026
- **Dokumen Terkait:** `docs/PRD.md`, `docs/SRS.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`

---

## 1. Arsitektur Sistem Tingkat Tinggi

Rupaka menggunakan arsitektur klien-backend tipis (*thin mobile client + Supabase BaaS*) dengan pola berlapis seragam di setiap modul fitur: **`Screen → Provider (ChangeNotifier) → Repository`**.

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (Flutter UI)"]
        S1["Auth & Profile Screens (Anggota 1)"]
        S2["Explore Screen (Anggota 2)"]
        S3["Publish & My Artworks Screens (Anggota 3)"]
        S4["Detail & Checkout QRIS Screens (Anggota 4)"]
        S5["Orders, Collection & Certificate Screens (Anggota 5)"]
    end

    subgraph STATE["State Layer (Provider / ChangeNotifier)"]
        P0["ThemeProvider (Light/Dark)"]
        P1["AuthProvider / ProfileProvider"]
        P2["ExploreProvider"]
        P3["PublishProvider / MyArtworksProvider"]
        P4["ArtworkDetailProvider / CheckoutProvider"]
        P5["IncomingOrdersProvider / CollectionProvider / ReviewProvider"]
    end

    subgraph DATA["Data & Service Layer"]
        R["Feature Repositories (*_repository.dart)"]
        LS["LocalStorageService (shared_preferences)"]
        GPS["LocationService (geolocator)"]
        MP["MediaPickerService (image_picker + file_picker)"]
        NF["LocalNotificationService (flutter_local_notifications)"]
    end

    subgraph SUPA["Supabase Backend"]
        AUTH["Supabase Auth (GoTrue)"]
        DB["PostgreSQL 5 Tabel + RLS + 3 RPC Atomik"]
        ST["Storage Bucket: rupaka-media (Privat + Signed URL)"]
    end

    S1 --> P1
    S1 --> P0
    S2 --> P2
    S3 --> P3
    S4 --> P4
    S5 --> P5

    P0 --> LS
    P1 --> R
    P2 --> R
    P3 --> R
    P4 --> R
    P5 --> R

    R --> AUTH
    R --> DB
    R --> ST
    R --> LS
    P2 --> GPS
    P3 --> GPS
    P3 --> MP
    P1 --> MP
    P4 --> MP
    P4 --> NF
```

---

## 2. Entity-Relationship Diagram (ERD — 5 Tabel PostgreSQL)

```mermaid
erDiagram
    PROFILES ||--o{ ARTWORKS : "creates (creator_id)"
    PROFILES ||--o{ ORDERS : "buys (buyer_id)"
    PROFILES ||--o{ ORDERS : "receives (creator_id)"
    PROFILES ||--o{ REVIEWS : "writes (buyer_id)"
    ARTWORKS ||--|| ARTWORK_ASSETS : "has_original_file (artwork_id)"
    ARTWORKS ||--o{ ORDERS : "ordered_in (artwork_id)"
    ARTWORKS ||--o{ REVIEWS : "reviewed_in (artwork_id)"
    ORDERS ||--o| REVIEWS : "verified_by (order_id)"

    PROFILES {
        uuid id PK
        text full_name
        text username UK
        text bio
        text avatar_url
        text qris_image_url
        text city
        double latitude
        double longitude
        timestamptz created_at
        timestamptz updated_at
    }

    ARTWORKS {
        uuid id PK
        uuid creator_id FK
        text title
        text description
        text category
        text license_type
        int price
        text preview_url
        text status
        text city
        double latitude
        double longitude
        timestamptz created_at
        timestamptz updated_at
    }

    ARTWORK_ASSETS {
        uuid id PK
        uuid artwork_id FK_UK
        text file_url
        text file_name
        bigint file_size_bytes
        timestamptz created_at
    }

    ORDERS {
        uuid id PK
        uuid artwork_id FK
        uuid buyer_id FK
        uuid creator_id FK
        int amount
        text payment_proof_url
        text status
        text rejection_reason
        text license_code UK
        timestamptz created_at
        timestamptz verified_at
    }

    REVIEWS {
        uuid id PK
        uuid artwork_id FK
        uuid order_id FK_UK
        uuid buyer_id FK
        smallint rating
        text comment
        timestamptz created_at
    }
```

---

## 3. Desain Database, RLS, dan 3 Fungsi RPC Atomik (Acuan `supabase/migrations/`)

Anggota 1 (`T01`) menempatkan skema berikut di `supabase/migrations/001_initial_schema.sql` dan `supabase/policies/002_rls_and_rpc.sql`.

### 3.1. DDL 5 Tabel + Constraint + Indeks

```sql
-- 1. PROFILES
create table public.profiles (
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
create table public.artworks (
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

-- 3. ARTWORK_ASSETS (File Asli — Dikunci RLS)
create table public.artwork_assets (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null unique references public.artworks(id) on delete cascade,
  file_url text not null,
  file_name text not null,
  file_size_bytes bigint not null default 0,
  created_at timestamptz not null default now()
);

-- 4. ORDERS
create table public.orders (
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

-- 5. REVIEWS (Verified Review)
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  artwork_id uuid not null references public.artworks(id) on delete cascade,
  order_id uuid not null unique references public.orders(id) on delete cascade,
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  comment text not null check (length(trim(comment)) >= 5),
  created_at timestamptz not null default now()
);

-- Indeks Performa Query
create index idx_artworks_status_created on public.artworks(status, created_at desc);
create index idx_artworks_creator on public.artworks(creator_id);
create index idx_artworks_category_license on public.artworks(category, license_type);
create index idx_orders_buyer_status on public.orders(buyer_id, status);
create index idx_orders_creator_status on public.orders(creator_id, status);
create index idx_orders_artwork_status on public.orders(artwork_id, status);
create index idx_reviews_artwork on public.reviews(artwork_id, created_at desc);
```

### 3.2. Kebijakan Row Level Security (RLS)

```sql
alter table public.profiles enable row level security;
alter table public.artworks enable row level security;
alter table public.artwork_assets enable row level security;
alter table public.orders enable row level security;
alter table public.reviews enable row level security;

-- PROFILES
create policy "profiles_select_all" on public.profiles
  for select using (true);
create policy "profiles_insert_own" on public.profiles
  for insert with check (auth.uid() = id);
create policy "profiles_update_own" on public.profiles
  for update using (auth.uid() = id);

-- ARTWORKS
create policy "artworks_select_public_or_owner" on public.artworks
  for select using (status in ('active', 'sold_out') or auth.uid() = creator_id);
create policy "artworks_insert_owner" on public.artworks
  for insert with check (auth.uid() = creator_id);
create policy "artworks_update_owner" on public.artworks
  for update using (auth.uid() = creator_id);
create policy "artworks_delete_owner" on public.artworks
  for delete using (auth.uid() = creator_id);

-- ARTWORK_ASSETS (KEAMANAN UTAMA)
create policy "artwork_assets_select_authorized" on public.artwork_assets
  for select using (
    exists (
      select 1 from public.artworks a
      where a.id = artwork_assets.artwork_id and a.creator_id = auth.uid()
    )
    or exists (
      select 1 from public.orders o
      where o.artwork_id = artwork_assets.artwork_id
        and o.buyer_id = auth.uid()
        and o.status = 'approved'
    )
  );
create policy "artwork_assets_insert_creator" on public.artwork_assets
  for insert with check (
    exists (
      select 1 from public.artworks a
      where a.id = artwork_assets.artwork_id and a.creator_id = auth.uid()
    )
  );

-- ORDERS
create policy "orders_select_buyer_or_creator" on public.orders
  for select using (auth.uid() = buyer_id or auth.uid() = creator_id);

-- Pembeli hanya boleh insert order 'pending' untuk karya berbayar 'active'
-- (Klaim gratis WAJIB lewat RPC claim_free_artwork agar pembeli tidak bisa bypass status 'approved')
create policy "orders_insert_paid_pending_only" on public.orders
  for insert with check (
    auth.uid() = buyer_id
    and buyer_id <> creator_id
    and status = 'pending'
    and license_code is null
    and payment_proof_url is not null
    and exists (
      select 1 from public.artworks a
      where a.id = orders.artwork_id
        and a.creator_id = orders.creator_id
        and a.status = 'active'
        and a.license_type in ('commercial', 'exclusive')
        and a.price = orders.amount
    )
  );

-- REVIEWS (VERIFIED REVIEW)
create policy "reviews_select_all" on public.reviews
  for select using (true);
create policy "reviews_insert_verified_buyer" on public.reviews
  for insert with check (
    auth.uid() = buyer_id
    and exists (
      select 1 from public.orders o
      where o.id = reviews.order_id
        and o.artwork_id = reviews.artwork_id
        and o.buyer_id = auth.uid()
        and o.status = 'approved'
    )
  );
```

### 3.3. Fungsi Generator Kode Lisensi & 3 RPC Atomik

```sql
-- Helper: Generate Kode Lisensi RPK-YYYY-XXXXXX (tanpa karakter ambigu 0/O/1/I)
create or replace function public.generate_license_code()
returns text
language plpgsql
as $$
declare
  v_chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_code text;
  v_suffix text;
  i integer;
begin
  loop
    v_suffix := '';
    for i in 1..6 loop
      v_suffix := v_suffix || substr(v_chars, floor(random() * length(v_chars) + 1)::int, 1);
    end loop;
    v_code := 'RPK-' || to_char(now(), 'YYYY') || '-' || v_suffix;
    exit when not exists (select 1 from public.orders where license_code = v_code);
  end loop;
  return v_code;
end;
$$;

-- RPC 1: Klaim Karya Gratis (Personal / Rp 0)
create or replace function public.claim_free_artwork(p_artwork_id uuid)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_art public.artworks;
  v_existing public.orders;
  v_order public.orders;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  select * into v_art from public.artworks where id = p_artwork_id;
  if not found then
    raise exception 'Karya tidak ditemukan.';
  end if;
  if v_art.status <> 'active' then
    raise exception 'Karya tidak tersedia untuk diklaim.';
  end if;
  if v_art.license_type <> 'personal' or v_art.price <> 0 then
    raise exception 'Karya ini berbayar dan tidak dapat diklaim gratis.';
  end if;
  if v_art.creator_id = v_uid then
    raise exception 'Kreator tidak dapat mengklaim karyanya sendiri.';
  end if;

  select * into v_existing from public.orders
  where artwork_id = p_artwork_id and buyer_id = v_uid and status = 'approved'
  limit 1;
  if found then
    return v_existing;
  end if;

  insert into public.orders (
    artwork_id, buyer_id, creator_id, amount, status, license_code, verified_at
  ) values (
    p_artwork_id, v_uid, v_art.creator_id, 0, 'approved', public.generate_license_code(), now()
  )
  returning * into v_order;

  return v_order;
end;
$$;

-- RPC 2: Persetujuan Pesanan oleh Kreator (Atomik + Auto Sold Out untuk Eksklusif)
create or replace function public.approve_rupaka_order(p_order_id uuid)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders;
  v_art public.artworks;
  v_updated public.orders;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Pesanan tidak ditemukan.';
  end if;
  if v_order.creator_id <> v_uid then
    raise exception 'Hanya kreator pemilik karya yang dapat menyetujui pesanan ini.';
  end if;
  if v_order.status <> 'pending' then
    raise exception 'Pesanan ini sudah diproses sebelumnya.';
  end if;

  -- Kunci baris artwork agar tidak terjadi double-approval pada karya eksklusif
  select * into v_art from public.artworks where id = v_order.artwork_id for update;
  if v_art.license_type = 'exclusive' and v_art.status = 'sold_out' then
    raise exception 'Karya eksklusif ini sudah terjual kepada pembeli lain.';
  end if;

  update public.orders
  set status = 'approved',
      license_code = public.generate_license_code(),
      verified_at = now()
  where id = p_order_id
  returning * into v_updated;

  if v_art.license_type = 'exclusive' then
    update public.artworks
    set status = 'sold_out', updated_at = now()
    where id = v_art.id;

    update public.orders
    set status = 'rejected',
        rejection_reason = 'Karya eksklusif telah terjual kepada pembeli lain',
        verified_at = now()
    where artwork_id = v_art.id
      and id <> p_order_id
      and status = 'pending';
  end if;

  return v_updated;
end;
$$;

-- RPC 3: Penolakan Pesanan oleh Kreator (Alasan Wajib >= 5 karakter)
create or replace function public.reject_rupaka_order(p_order_id uuid, p_reason text)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders;
  v_updated public.orders;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;
  if p_reason is null or length(trim(p_reason)) < 5 then
    raise exception 'Alasan penolakan wajib diisi minimal 5 karakter.';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'Pesanan tidak ditemukan.';
  end if;
  if v_order.creator_id <> v_uid then
    raise exception 'Hanya kreator pemilik karya yang dapat menolak pesanan ini.';
  end if;
  if v_order.status <> 'pending' then
    raise exception 'Pesanan ini sudah diproses sebelumnya.';
  end if;

  update public.orders
  set status = 'rejected',
      rejection_reason = trim(p_reason),
      verified_at = now()
  where id = p_order_id
  returning * into v_updated;

  return v_updated;
end;
$$;

revoke execute on function public.claim_free_artwork(uuid) from public, anon;
revoke execute on function public.approve_rupaka_order(uuid) from public, anon;
revoke execute on function public.reject_rupaka_order(uuid, text) from public, anon;
grant execute on function public.claim_free_artwork(uuid) to authenticated;
grant execute on function public.approve_rupaka_order(uuid) to authenticated;
grant execute on function public.reject_rupaka_order(uuid, text) to authenticated;

-- TRIGGER: Auto-create baris profiles untuk pengguna Email maupun OAuth (Google & Facebook)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_full_name text;
  v_base_username text;
  v_username text;
begin
  v_full_name := coalesce(
    nullif(trim(new.raw_user_meta_data->>'full_name'), ''),
    nullif(trim(new.raw_user_meta_data->>'name'), ''),
    split_part(coalesce(new.email, 'kreator'), '@', 1)
  );

  v_base_username := regexp_replace(
    lower(coalesce(nullif(trim(new.raw_user_meta_data->>'username'), ''), split_part(coalesce(new.email, 'user'), '@', 1))),
    '[^a-z0-9_]',
    '',
    'g'
  );
  if length(v_base_username) < 3 then
    v_base_username := 'rupaka';
  end if;
  v_username := v_base_username || '_' || substr(replace(new.id::text, '-', ''), 1, 6);

  insert into public.profiles (id, full_name, username, avatar_url)
  values (
    new.id,
    v_full_name,
    v_username,
    nullif(trim(coalesce(new.raw_user_meta_data->>'avatar_url', new.raw_user_meta_data->>'picture', '')), '')
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
```

---

## 4. Desain Storage Bucket `rupaka-media`

Bucket tunggal: **`rupaka-media`** dikonfigurasi **Privat (`public = false`)** dengan kebijakan RLS pada `storage.objects` berdasarkan prefix folder:

| Prefix Folder | Tipe File | Maks Ukuran | Kebijakan Baca (`SELECT`) | Kebijakan Tulis (`INSERT/UPDATE`) | Mekanisme Akses di Flutter |
|---|---|---|---|---|---|
| `avatars/{user_id}/` | `JPG`, `PNG` | 5 MB | Semua `authenticated` | `auth.uid() = user_id` | Signed URL (24 jam) + `cached_network_image` |
| `qris/{user_id}/` | `JPG`, `PNG` | 5 MB | Semua `authenticated` | `auth.uid() = user_id` | Signed URL (1 jam) |
| `previews/{artwork_id}/` | `JPG`, `PNG` | 5 MB | Semua `authenticated` | Kreator pemilik `artwork_id` | Signed URL (24 jam) + `cached_network_image` |
| `assets/{artwork_id}/` | `PNG`, `JPG`, `PDF`, `ZIP` | 25 MB | **Hanya** kreator pemilik ATAU pembeli dengan `orders.status = 'approved'` | Kreator pemilik `artwork_id` | Signed URL singkat (**60 detik**, `download: true`) via `CollectionRepository` |
| `payment-proofs/{order_id}/` | `JPG`, `PNG` | 5 MB | **Hanya** `buyer_id` atau `creator_id` pada `orders` | `auth.uid() = buyer_id` | Signed URL (5 menit) di `IncomingOrdersScreen` |

> **Catatan Implementasi:** Kolom `preview_url`, `avatar_url`, `qris_image_url`, `file_url`, dan `payment_proof_url` menyimpan **storage path relatif** (contoh: `previews/<artwork_id>/cover.jpg` atau `assets/<artwork_id>/ebook.pdf`), lalu Repository membuat Signed URL saat data dibaca. Dengan demikian tautan lama tidak pernah usang permanen dan kebijakan privat tetap terjaga.

---

## 5. State Machine Transaksi & Status Karya

```mermaid
stateDiagram-v2
    [*] --> Approved : Karya Personal (Rp 0) via RPC claim_free_artwork
    [*] --> Pending : Karya Berbayar (Checkout QRIS + Bukti Bayar)
    Pending --> Approved : Kreator Setujui via RPC approve_rupaka_order (terbit RPK-YYYY-XXXXXX)
    Pending --> Rejected : Kreator Tolak via RPC reject_rupaka_order (alasan wajib)
    Pending --> Rejected : Otomatis ditolak jika karya Eksklusif terjual ke pembeli lain
    Approved --> [*] : Akses artwork_assets terbuka + Sertifikat Offline + Verified Review
    Rejected --> [*] : Akses file asli tetap terkunci
```

```mermaid
stateDiagram-v2
    [*] --> Active : Publish Karya
    Active --> Archived : Kreator Arsipkan di Karyaku
    Archived --> Active : Kreator Aktifkan Kembali
    Active --> SoldOut : Pesanan Eksklusif Disetujui (Otomatis oleh RPC)
    SoldOut --> [*] : Permanen terjual (tombol beli nonaktif)
```

---

## 6. Kontrak Modul Kode Flutter (Interfaces & File Map)

Seluruh anggota tim wajib mengikuti nama kelas, file, dan method di bawah agar integrasi antar-modul mulus tanpa konflik:

### 6.1. Shared Core & Models (`Anggota 1 — Rendi Wija Kusuma`)
- `lib/core/config/env_config.dart`: `EnvConfig.supabaseUrl`, `EnvConfig.supabaseAnonKey` (`String.fromEnvironment`).
- `lib/core/theme/app_colors.dart` & `app_theme.dart`: `AppTheme.light()`, `AppTheme.dark()`.
- `lib/core/theme/theme_provider.dart`: `ThemeProvider extends ChangeNotifier` (`themeMode`, `toggleTheme()`, persist ke `shared_preferences`).
- `lib/core/services/location_service.dart`: `getCurrentPosition()`, `calculateDistanceKm(lat1, lng1, lat2, lng2)` (rumus Haversine).
- `lib/core/services/media_picker_service.dart`: `pickImage({required ImageSource source})`, `pickAssetFile()` (`allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf', 'zip']`, validasi 5 MB / 25 MB).
- `lib/core/services/local_notification_service.dart`: `init()`, `requestPermissionIfNeeded()`, `showTransactionNotification({required int id, required String title, required String body})`.
- `lib/core/widgets/` (**Shared UI & Motion Kit — wajib dipakai Anggota 2–5**):
  - `rupaka_shimmer.dart`: `RupakaShimmer`, `ExploreGridSkeleton`, `DetailSkeleton`, `OrderListSkeleton`.
  - `rupaka_button.dart`: `RupakaButton` (`minHeight: 48`, built-in loading spinner, press scale `0.97`, `HapticFeedback.lightImpact()`).
  - `rupaka_overlays.dart`: `showRupakaSheet(...)`, `showRupakaDialog(...)`, `showRupakaSnackBar(...)`, `showRupakaImageLightbox(...)` (`InteractiveViewer`).
  - `watermark_overlay.dart`, `license_badge.dart`, `offline_banner.dart`, `rupaka_state_views.dart` (`RupakaEmptyState`, `RupakaErrorView`).
- `lib/models/`: `ProfileModel`, `ArtworkModel`, `ArtworkAssetModel`, `OrderModel`, `ReviewModel` (lengkap `fromJson`, `toJson`, `copyWith`).

### 6.2. Kontrak 5 Modul Fitur

| Modul | Repository (`data/`) | Provider (`presentation/providers/`) | Screens (`presentation/screens/`) |
|---|---|---|---|
| **1. `auth_profile`** (Rendi) | `AuthRepository` (+ `signInWithOAuth` Google/Facebook, Deep Link `io.rupaka.app://login-callback/`), `ProfileRepository` | `AuthProvider`, `ProfileProvider` | `WelcomeScreen`, `LoginScreen`, `RegisterScreen`, `ProfileScreen`, `QrisSetupScreen`, `AboutScreen` |
| **2. `explore`** (Brilianta) | `ExploreRepository`, `ExploreCacheService` | `ExploreProvider` | `ExploreScreen` |
| **3. `publish`** (Tri Lindyasari) | `PublishRepository`, `DraftStorageService` | `PublishProvider`, `MyArtworksProvider` | `PublishScreen`, `MyArtworksScreen` |
| **4. `detail_checkout`** (Gena) | `DetailCheckoutRepository` | `ArtworkDetailProvider`, `CheckoutProvider` | `ArtworkDetailScreen`, `CheckoutQrisScreen` |
| **5. `orders_collection`** (Alit) | `OrdersRepository`, `CollectionRepository`, `ReviewRepository` | `IncomingOrdersProvider`, `CollectionProvider`, `ReviewProvider` | `IncomingOrdersScreen`, `CollectionScreen`, `LicenseCertificateScreen` |

---

## 7. Skema Penyimpanan Lokal (`shared_preferences`)

Semua kunci lokal diberi versi agar mudah dimigrasi dan tidak saling menimpa antar-modul:

| Key `shared_preferences` | Pemilik | Format Nilai | Kegunaan |
|---|---|---|---|
| `rupaka_theme_mode_v1` | Anggota 1 (`ThemeProvider`) | String (`'light'` / `'dark'` / `'system'`) | Preferensi Light/Dark Mode |
| `rupaka_welcome_seen_v1` | Anggota 1 (`AppRouter` / `WelcomeScreen`) | Boolean (`true` / `false`) | Menandai pengguna sudah melihat `WelcomeScreen` saat pertama instal |
| `rupaka_explore_cache_v1` | Anggota 2 (`ExploreCacheService`) | JSON Object `{ "updatedAt": ISO8601, "items": [ArtworkModel...] }` (maks 50 item) | Galeri *Explore* offline |
| `rupaka_publish_draft_v1` | Anggota 3 (`DraftStorageService`) | JSON Object `{ "title", "description", "category", "licenseType", "price", "city", "latitude", "longitude", "savedAt" }` | Auto-save draf form Publish |
| `rupaka_offline_certs_v1` | Anggota 5 (`CollectionRepository`) | JSON Array `[{ "orderId", "licenseCode", "artworkTitle", "creatorName", "buyerName", "licenseType", "verifiedAt", "previewSignedUrl" }]` | Kartu *Sertifikat Lisensi Offline* |

---

## 8. Formula Jarak GPS (Haversine — `LocationService`)

Digunakan Anggota 2 pada fitur *"Kreator Terdekat"*:

$$
d = 2 R \cdot \arcsin\left(\sqrt{\sin^2\left(\frac{\Delta\phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta\lambda}{2}\right)}\right)
$$

dengan jari-jari bumi $R = 6371\text{ km}$, $\phi$ = lintang dalam radian, dan $\lambda$ = bujur dalam radian. Hasil diformat: `< 1 km` → `"< 1 km"`, `1–99 km` → `"X,Y km"`, `>= 100 km` → `"X km"`.
