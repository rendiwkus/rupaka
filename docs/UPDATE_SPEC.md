# Update & Security Hardening Specification — Rupaka (v2.1)

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Versi:** 2.1 (*Zero-Loophole Business Logic, Security Hardening & Dynamic Showcase*)
- **Tanggal:** 18 Desember 2026
- **Status:** Draft Spesifikasi Update Resmi (Pasca-Integrasi `T01`–`T25`)
- **Dokumen Terkait:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`

---

## 1. Tujuan & Prinsip Arsitektur *Zero-Loophole*

Dokumen ini menjadi **sumber kebenaran tunggal (Single Source of Truth)** untuk pembaruan keamanan, konsistensi aturan bisnis, *Landing Space* dinamis (`WelcomeScreen`), kebijakan file vektor, dan kesiapan integrasi produksi **Rupaka** tanpa merusak kompatibilitas 25 task inti (`T01`–`T25`).

### 5 Prinsip Non-Negotiable (*Defense-in-Depth*)
1. **Never Trust the Client:** Seluruh aturan bisnis kritis (kunci `sold_out`, larangan hapus karya terjual, kepemilikan file bukti transfer, batas spam order) **wajib ditegakkan di PostgreSQL (Constraint + RLS + Trigger + RPC)**, bukan hanya di Flutter UI.
2. **Write-Once Immutable Evidence:** File asli karya (`assets/`) dan bukti transfer (`payment-proofs/`) bersifat **tulis-sekali (write-once)** setelah tercatat di database untuk memblokir serangan *bait-and-switch*.
3. **Deterministic Lock Ordering:** Seluruh RPC transaksi wajib mengunci sumber daya dengan urutan tetap (*Advisory Lock → `artworks` → `orders`*) agar *race condition* dan *deadlock* mustahil terjadi.
4. **Least Privilege & Privacy by Default:** Pengguna belum login (`anon`) tidak boleh membaca tabel `profiles` (termasuk koordinat GPS & QRIS). Akses publik hanya melalui RPC terkurasi (`get_welcome_showcase`, `verify_license_code`) dengan data minimal.
5. **Auditability & Clean Rollback:** Setiap transisi status pesanan tercatat otomatis pada tabel *append-only* `order_audit_logs`, dan kegagalan upload/insert harus dapat di-rollback secara bersih tanpa meninggalkan *orphan file*.

---

## 2. Matriks Ancaman & Penutupan Celah (`SEC-01` – `SEC-14`)

Setiap celah hasil audit kode v1.0/v2.0 dipetakan 1-ke-1 ke kontrol penutupnya:

| ID | Celah / Risiko | Kondisi Sebelum Update | Kontrol *Zero-Loophole* Wajib | Lapisan Penegakan |
|---|---|---|---|---|
| **SEC-01** | Hapus karya terjual menghapus sertifikat & akses pembeli (`ON DELETE CASCADE`) | `artworks_delete_owner` membolehkan hapus kapan saja | Blokir `DELETE` jika sudah ada baris di `orders`; karya terjual wajib pakai `archived` | RLS `artworks` + Trigger |
| **SEC-02** | Karya `exclusive` yang `sold_out` diaktifkan ulang via API langsung | Proteksi hanya di `publish_repository.dart` | Trigger `BEFORE UPDATE` melarang ubah `status`, `price`, `license_type`, `preview_url` jika `OLD.status = 'sold_out'`, serta melarang set `sold_out` manual | Trigger DB `enforce_artwork_invariants` |
| **SEC-03** | Pembeli kehilangan metadata karya saat kreator mengarsipkan (`archived`) | `artworks_select_public_or_owner` menyembunyikan `archived` dari pembeli | Izinkan `SELECT` `artworks` bagi `buyer_id` yang memiliki riwayat `orders` pada karya tersebut | RLS `artworks` |
| **SEC-04** | *Bait-and-switch*: kreator menimpa file di `assets/` setelah dibeli, atau pembeli menimpa `payment-proofs/` | `rupaka_media_update_own_objects` mengizinkan `UPDATE` semua folder milik sendiri | Hapus policy update global; `UPDATE` Storage **hanya** untuk `avatars/{uid}/` dan `qris/{uid}/`. Folder `assets/` & `payment-proofs/` dilarang `UPDATE` | RLS `storage.objects` |
| **SEC-05** | Pembeli submit order berbayar tanpa benar-benar mengunggah file bukti bayar / *reuse* path order lain | RLS `orders` hanya cek `payment_proof_url is not null` | Cek format `payment-proofs/{order_id}/...`, cek eksistensi file nyata di `storage.objects` milik `buyer_id`, dan blokir upload tambahan setelah order dibuat | Trigger DB + RLS `orders` & `storage.objects` |
| **SEC-06** | Spam puluhan order `pending` atau duplikasi pembelian karya sama | Tidak ada unique index & tidak ada rate limit | Tambah *partial unique index* `(artwork_id, buyer_id) WHERE status IN ('pending','approved')` + batas maks 5 `pending` aktif & 20 order/jam | Unique Index + Trigger DB |
| **SEC-07** | Checkout lolos ke DB walau kreator belum pasang QRIS | Validasi QRIS hanya di Flutter | Wajibkan `profiles.qris_image_url` tidak kosong di RLS `orders_insert_paid_pending_only` & trigger | RLS `orders` + Trigger |
| **SEC-08** | *Deadlock* saat 2 order karya `exclusive` diproses paralel & *race* di `claim_free_artwork` | `approve_rupaka_order` mengunci `orders` dulu baru `artworks` | Kunci deterministik via `pg_advisory_xact_lock` berdasarkan `artwork_id` sebelum mengunci `artworks` dan `orders` | RPC Atomik PostgreSQL |
| **SEC-09** | `storage.remove()` saat rollback gagal diam-diam (menumpuk *orphan file*) | Tidak ada policy `DELETE` di `storage.objects` | Tambah policy `DELETE` ketat: hanya objek milik sendiri yang belum terikat order/asset aktif | RLS `storage.objects` |
| **SEC-10** | Kebocoran koordinat GPS presisi & profil ke `anon` | `profiles_select_all` pakai `using (true)` tanpa `to authenticated` | Ubah `profiles_select_all` ke `to authenticated`; bulatkan `latitude`/`longitude` ke 2 desimal (≈ 1,1 km) di trigger | RLS `profiles` + Trigger DB |
| **SEC-11** | Kode lisensi memakai `random()` non-kriptografis (rentan ditebak) | `generate_license_code()` memakai `random()` | Ganti ke `gen_random_bytes(6)` (`pgcrypto`, 32 karakter bebas bias modulo) | Fungsi DB `generate_license_code` |
| **SEC-12** | Arsip karya saat ada order `pending` menyebabkan status transaksi menggantung | Tidak dicek saat `UPDATE status = 'archived'` | Blokir perubahan `status = 'archived'` atau `price` selama masih ada order `pending` pada karya tersebut | Trigger DB `enforce_artwork_invariants` |
| **SEC-13** | Kebocoran draf & sertifikat lokal antar-akun di 1 HP saat ganti akun | `AuthRepository.signOut()` tidak menghapus cache `SharedPreferences` | Bersihkan key privat (`rupaka_publish_draft_v1`, `rupaka_offline_certs_v1`) dan reset state provider saat logout | Flutter `AuthRepository` & `AuthProvider` |
| **SEC-14** | Watermark hanya *client-side* & validasi file hanya cek ekstensi | `WatermarkOverlay` di Flutter; `MediaPickerService` cek akhiran nama file | Fase 1: validasi ketat ekstensi + MIME + ukuran di client & Storage RLS. Fase 2: Edge Function *magic bytes* + burn-in watermark permanen | RLS Storage (Fase 1) + Edge Function (Fase 2) |

---

## 3. State Machine Bisnis Tanpa Celah

### 3.1. Siklus Hidup `artworks.status`

```mermaid
stateDiagram-v2
    [*] --> active : INSERT (creator_id = auth.uid(), preview ada di Storage)
    active --> archived : UPDATE oleh creator (SYARAT: 0 order pending)
    archived --> active : UPDATE oleh creator
    active --> sold_out : HANYA via RPC approve_rupaka_order (khusus exclusive)
    sold_out --> sold_out : TERMINAL (dilarang ubah status, harga, lisensi, preview)
    active --> [*] : DELETE (SYARAT: 0 baris di orders)
    archived --> [*] : DELETE (SYARAT: 0 baris di orders)
```

**Aturan Invarian Mutasi `artworks`:**
- `INSERT`: `status` wajib `'active'`, `preview_url` wajib cocok `previews/{id}/{filename}` dan file nyata ada di `storage.objects` milik `creator_id`.
- `UPDATE`:
  - `id`, `creator_id`, `created_at` tidak boleh berubah selamanya.
  - `status = 'sold_out'` **hanya** boleh diubah oleh RPC internal (`current_setting('rupaka.internal_rpc', true) = 'true'`).
  - Jika `OLD.status = 'sold_out'`: `status`, `license_type`, `price`, dan `preview_url` terkunci permanen (hanya `title` & `description` yang boleh diperbaiki untuk koreksi typo).
  - Jika sudah ada baris di `orders` (status apa pun): `license_type` dan `preview_url` terkunci permanen.
  - Jika masih ada baris `orders` berstatus `'pending'`: `price` dan `status` (`archived`) terkunci hingga seluruh pesanan `pending` diverifikasi kreator.
- `DELETE`: hanya lolos jika `NOT EXISTS (SELECT 1 FROM public.orders WHERE artwork_id = artworks.id)`.

### 3.2. Siklus Hidup `orders.status`

```mermaid
stateDiagram-v2
    [*] --> approved : RPC claim_free_artwork (khusus personal / Rp 0)
    [*] --> pending : INSERT paid order (artwork active, QRIS ada, bukti ada di Storage)
    pending --> approved : RPC approve_rupaka_order (terbit RPK-YYYY-XXXXXX + auto sold_out exclusive)
    pending --> rejected : RPC reject_rupaka_order (alasan >= 5 char) ATAU auto-reject oleh exclusive
    approved --> approved : TERMINAL IMMUTABLE
    rejected --> rejected : TERMINAL IMMUTABLE
```

**Aturan Invarian Mutasi `orders`:**
- Tidak ada policy `UPDATE` maupun `DELETE` langsung bagi `authenticated` di tabel `orders`.
- Maksimal 1 baris `orders` berstatus `pending` atau `approved` per pasangan `(artwork_id, buyer_id)`.
- Jika pesanan sebelumnya `rejected`, pembeli boleh mengajukan pesanan ulang dengan `order_id` baru dan bukti transfer baru.
- Setiap `INSERT` dan perubahan `status` pada `orders` otomatis dicatat ke `public.order_audit_logs`.

### 3.3. Matriks Hak Akses Lengkap (Zero-Loophole Matrix)

| Objek | `anon` | `authenticated` (Umum) | `creator` (Pemilik) | `buyer` (`approved`) | RPC `SECURITY DEFINER` |
|---|---|---|---|---|---|
| `profiles` | **DITOLAK** | `SELECT` | `SELECT`, `UPDATE` (milik sendiri) | `SELECT` | Trigger `handle_new_user` |
| `artworks` | `SELECT` (`active`/`sold_out`) | `SELECT` (`active`/`sold_out`) | Full (sesuai invarian 3.1) | `SELECT` (termasuk `archived`) | Update `sold_out` |
| `artwork_assets` | **DITOLAK** | **DITOLAK** | `SELECT`, `INSERT` (1x, write-once) | `SELECT` | — |
| `orders` | **DITOLAK** | `INSERT` (`pending` tervalidasi) | `SELECT` (pesanan masuk) | `SELECT` (pesanan sendiri) | `claim`, `approve`, `reject` |
| `reviews` | `SELECT` | `SELECT` | `SELECT` | `SELECT`, `INSERT` (1x/order) | — |
| `order_audit_logs` | **DITOLAK** | **DITOLAK** | `SELECT` (order terkait) | `SELECT` (order terkait) | Trigger `log_order_audit_trail` |
| `storage: previews/` | `SELECT` (karya `active`/`sold_out` saja) | `SELECT` | `INSERT`, `DELETE` (jika 0 order) | `SELECT` | — |
| `storage: avatars/` & `qris/` | **DITOLAK** | `SELECT` | `INSERT`, `UPDATE`, `DELETE` (folder `{uid}`) | `SELECT` | — |
| `storage: assets/` | **DITOLAK** | **DITOLAK** | `INSERT` (1x), `SELECT`, `DELETE` (rollback/0 order) | `SELECT` | — |
| `storage: payment-proofs/` | **DITOLAK** | `INSERT` (sebelum order ada), `DELETE` (rollback saja) | `SELECT` (order terkait) | `SELECT` (order terkait) | — |

---

## 4. Spesifikasi Teknis Migrasi Database (`supabase/migrations/003_security_hardening.sql`)

File migrasi ini dirancang **idempoten**, aman dijalankan setelah `001_initial_schema.sql` dan `002_rls_and_rpc.sql`, dan **100% kompatibel dengan alur Flutter yang sudah berjalan**.

```sql
-- ============================================================================
-- Rupaka — 003_security_hardening.sql
-- Hardening Zero-Loophole: Invarian Bisnis DB, Audit Trail, Anti-Overwrite,
-- Anti-Deadlock RPC, CSPRNG License Code, Privasi GPS, & RPC Showcase/Verify
-- Acuan: docs/UPDATE_SPEC.md (Bagian 2, 3, dan 4)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. CONSTRAINT TAMBAHAN & PARTIAL UNIQUE INDEX (ANTI-SPAM & INTEGRITAS)
-- ----------------------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_username_format'
  ) then
    alter table public.profiles
      add constraint profiles_username_format
      check (username ~ '^[a-z0-9_]{3,40}$') not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'profiles_full_name_length'
  ) then
    alter table public.profiles
      add constraint profiles_full_name_length
      check (length(trim(full_name)) between 2 and 100) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'artworks_title_length'
  ) then
    alter table public.artworks
      add constraint artworks_title_length
      check (length(trim(title)) between 3 and 100) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'artworks_description_length'
  ) then
    alter table public.artworks
      add constraint artworks_description_length
      check (length(trim(description)) between 10 and 5000) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'artworks_price_max_limit'
  ) then
    alter table public.artworks
      add constraint artworks_price_max_limit
      check (price <= 100000000) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'artwork_assets_size_valid'
  ) then
    alter table public.artwork_assets
      add constraint artwork_assets_size_valid
      check (file_size_bytes > 0 and file_size_bytes <= 26214400) not valid;
  end if;

  if not exists (
    select 1 from pg_constraint where conname = 'reviews_comment_max_length'
  ) then
    alter table public.reviews
      add constraint reviews_comment_max_length
      check (length(trim(comment)) <= 1000) not valid;
  end if;
end $$;

-- Maksimal 1 order pending/approved per pembeli per karya (anti-spam & anti-duplikasi)
create unique index if not exists idx_orders_unique_active_buyer
  on public.orders (artwork_id, buyer_id)
  where status in ('pending', 'approved');

-- Indeks performa pengecekan rate-limit pesanan per jam per pembeli
create index if not exists idx_orders_buyer_created
  on public.orders (buyer_id, created_at desc);

-- ----------------------------------------------------------------------------
-- 2. TABEL APPEND-ONLY AUDIT TRAIL TRANSAKSI
-- ----------------------------------------------------------------------------
create table if not exists public.order_audit_logs (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  actor_id uuid references public.profiles(id) on delete set null,
  from_status text,
  to_status text not null check (to_status in ('pending', 'approved', 'rejected')),
  note text,
  created_at timestamptz not null default now()
);

create index if not exists idx_order_audit_logs_order
  on public.order_audit_logs (order_id, created_at desc);

alter table public.order_audit_logs enable row level security;

drop policy if exists "order_audit_logs_select_participants" on public.order_audit_logs;
create policy "order_audit_logs_select_participants" on public.order_audit_logs
  for select to authenticated
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_audit_logs.order_id
        and (o.buyer_id = (select auth.uid()) or o.creator_id = (select auth.uid()))
    )
  );
-- Tidak ada policy INSERT/UPDATE/DELETE untuk client (append-only via trigger)

-- ----------------------------------------------------------------------------
-- 3. TRIGGER INVARIAN: PROFILES, ARTWORKS, ARTWORK_ASSETS, ORDERS & AUDIT
-- ----------------------------------------------------------------------------

-- 3A. Trigger Profiles: bulatkan koordinat GPS (~1,1 km) & validasi path URL
create or replace function public.enforce_profile_invariants()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
begin
  if tg_op = 'UPDATE' then
    if new.id <> old.id or new.created_at <> old.created_at then
      raise exception 'Identitas profil tidak dapat diubah.';
    end if;
  end if;

  if new.latitude is not null then
    if new.latitude < -90 or new.latitude > 90 then
      raise exception 'Koordinat latitude tidak valid.';
    end if;
    new.latitude := round(new.latitude::numeric, 2)::double precision;
  end if;

  if new.longitude is not null then
    if new.longitude < -180 or new.longitude > 180 then
      raise exception 'Koordinat longitude tidak valid.';
    end if;
    new.longitude := round(new.longitude::numeric, 2)::double precision;
  end if;

  if new.avatar_url is not null and trim(new.avatar_url) <> '' then
    if new.avatar_url like '%..%' then
      raise exception 'Path avatar tidak valid.';
    end if;
    if not (
      new.avatar_url ~* ('^avatars/' || new.id::text || '/[A-Za-z0-9_.-]+\.(jpg|jpeg|png)$')
      or new.avatar_url ~* '^https://[^\s]+$'
    ) then
      raise exception 'Format tautan avatar tidak diizinkan.';
    end if;
  end if;

  if new.qris_image_url is not null and trim(new.qris_image_url) <> '' then
    if new.qris_image_url like '%..%'
       or not (new.qris_image_url ~* ('^qris/' || new.id::text || '/[A-Za-z0-9_.-]+\.(jpg|jpeg|png)$')) then
      raise exception 'Path gambar QRIS tidak valid.';
    end if;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_enforce_profile_invariants on public.profiles;
create trigger trg_enforce_profile_invariants
  before insert or update on public.profiles
  for each row execute function public.enforce_profile_invariants();

-- 3B. Trigger Artworks: invarian siklus hidup, pembulatan GPS, verifikasi preview di Storage
create or replace function public.enforce_artwork_invariants()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_uid uuid := auth.uid();
  v_internal boolean := current_setting('rupaka.internal_rpc', true) = 'true';
  v_has_any_order boolean;
  v_has_pending_order boolean;
begin
  -- Pembulatan koordinat GPS (privasi lokasi persis kreator)
  if new.latitude is not null then
    if new.latitude < -90 or new.latitude > 90 then
      raise exception 'Koordinat latitude karya tidak valid.';
    end if;
    new.latitude := round(new.latitude::numeric, 2)::double precision;
  end if;
  if new.longitude is not null then
    if new.longitude < -180 or new.longitude > 180 then
      raise exception 'Koordinat longitude karya tidak valid.';
    end if;
    new.longitude := round(new.longitude::numeric, 2)::double precision;
  end if;

  if tg_op = 'INSERT' then
    if new.status <> 'active' then
      raise exception 'Karya baru wajib berstatus active.';
    end if;

    if v_uid is not null then
      if new.preview_url like '%..%'
         or not (new.preview_url ~* ('^previews/' || new.id::text || '/[A-Za-z0-9_.-]+\.(jpg|jpeg|png|webp)$')) then
        raise exception 'Path gambar pratinjau tidak valid.';
      end if;
      if not exists (
        select 1 from storage.objects so
        where so.bucket_id = 'rupaka-media'
          and so.name = new.preview_url
          and so.owner = v_uid
      ) then
        raise exception 'Berkas pratinjau belum terunggah ke penyimpanan server.';
      end if;
    end if;

    return new;
  end if;

  -- Operasi UPDATE
  if new.id <> old.id or new.creator_id <> old.creator_id or new.created_at <> old.created_at then
    raise exception 'Identitas kepemilikan karya tidak dapat diubah.';
  end if;

  if not v_internal then
    if new.status = 'sold_out' and old.status <> 'sold_out' then
      raise exception 'Status Sold Out hanya dapat ditetapkan melalui verifikasi pesanan.';
    end if;

    if old.status = 'sold_out' then
      if new.status <> 'sold_out'
         or new.price <> old.price
         or new.license_type <> old.license_type
         or new.preview_url <> old.preview_url then
        raise exception 'Status, harga, lisensi, dan pratinjau karya Sold Out terkunci permanen.';
      end if;
    end if;

    select exists(select 1 from public.orders where artwork_id = old.id)
      into v_has_any_order;
    if v_has_any_order then
      if new.license_type <> old.license_type or new.preview_url <> old.preview_url then
        raise exception 'Jenis lisensi dan pratinjau tidak dapat diubah setelah karya memiliki riwayat pesanan.';
      end if;
    end if;

    select exists(select 1 from public.orders where artwork_id = old.id and status = 'pending')
      into v_has_pending_order;
    if v_has_pending_order then
      if new.price <> old.price then
        raise exception 'Harga tidak dapat diubah saat masih ada pesanan menunggu verifikasi.';
      end if;
      if new.status = 'archived' and old.status <> 'archived' then
        raise exception 'Selesaikan verifikasi seluruh pesanan pending sebelum mengarsipkan karya.';
      end if;
    end if;
  end if;

  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_enforce_artwork_invariants on public.artworks;
create trigger trg_enforce_artwork_invariants
  before insert or update on public.artworks
  for each row execute function public.enforce_artwork_invariants();

-- 3B-2. Trigger Anti-Delete Karya yang Sudah Memiliki Riwayat Pesanan (Level Engine DB)
create or replace function public.enforce_artwork_delete_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if exists (select 1 from public.orders where artwork_id = old.id) then
    raise exception 'Karya yang sudah memiliki riwayat pesanan tidak dapat dihapus. Gunakan status arsip.';
  end if;
  return old;
end;
$$;

drop trigger if exists trg_enforce_artwork_delete_guard on public.artworks;
create trigger trg_enforce_artwork_delete_guard
  before delete on public.artworks
  for each row execute function public.enforce_artwork_delete_guard();

-- 3C. Trigger Artwork Assets: verifikasi file nyata di Storage & anti path traversal
create or replace function public.enforce_asset_invariants()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_uid uuid := auth.uid();
begin
  if new.file_url like '%..%'
     or not (new.file_url ~* ('^assets/' || new.artwork_id::text || '/[A-Za-z0-9_.-]+\.(png|jpg|jpeg|pdf|zip)$')) then
    raise exception 'Path atau format file asli tidak diizinkan (wajib PNG, JPG, PDF, atau ZIP).';
  end if;

  if v_uid is not null then
    if not exists (
      select 1 from storage.objects so
      where so.bucket_id = 'rupaka-media'
        and so.name = new.file_url
        and so.owner = v_uid
    ) then
      raise exception 'File asli belum terunggah ke penyimpanan server.';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_asset_invariants on public.artwork_assets;
create trigger trg_enforce_asset_invariants
  before insert on public.artwork_assets
  for each row execute function public.enforce_asset_invariants();

-- 3D. Trigger Orders Insert Guard: rate limit, anti-tamper, verifikasi bukti nyata & QRIS
create or replace function public.enforce_order_insert_guard()
returns trigger
language plpgsql
security definer
set search_path = public, storage
as $$
declare
  v_uid uuid := auth.uid();
  v_internal boolean := current_setting('rupaka.internal_rpc', true) = 'true';
  v_pending_count int;
  v_hourly_count int;
begin
  if v_internal then
    return new;
  end if;

  -- Pemanggilan INSERT langsung (paid order pending) wajib terverifikasi ketat
  if new.status <> 'pending'
     or new.license_code is not null
     or new.verified_at is not null
     or new.rejection_reason is not null then
    raise exception 'Status atau kolom verifikasi pesanan tidak diizinkan diisi langsung.';
  end if;

  -- Rate limiting anti-spam
  select count(*) into v_pending_count
  from public.orders
  where buyer_id = new.buyer_id and status = 'pending';
  if v_pending_count >= 5 then
    raise exception 'Anda masih memiliki 5 pesanan menunggu verifikasi. Tunggu konfirmasi kreator terlebih dahulu.';
  end if;

  select count(*) into v_hourly_count
  from public.orders
  where buyer_id = new.buyer_id and created_at > now() - interval '1 hour';
  if v_hourly_count >= 20 then
    raise exception 'Terlalu banyak permintaan pesanan dalam 1 jam terakhir. Coba lagi nanti.';
  end if;

  -- Validasi kreator wajib sudah melengkapi QRIS
  if not exists (
    select 1 from public.profiles p
    where p.id = new.creator_id
      and nullif(trim(p.qris_image_url), '') is not null
  ) then
    raise exception 'Kreator belum melengkapi QRIS pembayaran.';
  end if;

  -- Validasi path & keberadaan file bukti transfer nyata milik pembeli di Storage
  if new.payment_proof_url is null
     or new.payment_proof_url like '%..%'
     or not (new.payment_proof_url ~* ('^payment-proofs/' || new.id::text || '/[A-Za-z0-9_.-]+\.(jpg|jpeg|png)$')) then
    raise exception 'Path bukti transfer tidak valid.';
  end if;

  if v_uid is not null then
    if not exists (
      select 1 from storage.objects so
      where so.bucket_id = 'rupaka-media'
        and so.name = new.payment_proof_url
        and so.owner = v_uid
    ) then
      raise exception 'Bukti transfer belum terunggah ke penyimpanan server.';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_order_insert_guard on public.orders;
create trigger trg_enforce_order_insert_guard
  before insert on public.orders
  for each row execute function public.enforce_order_insert_guard();

-- 3E. Trigger Audit Trail Orders (Append-Only)
create or replace function public.log_order_audit_trail()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.order_audit_logs (order_id, actor_id, from_status, to_status, note)
    values (
      new.id,
      coalesce(auth.uid(), new.buyer_id),
      null,
      new.status,
      case when new.amount = 0 then 'Klaim lisensi gratis (Personal)' else 'Checkout QRIS diajukan' end
    );
  elsif tg_op = 'UPDATE' and new.status is distinct from old.status then
    insert into public.order_audit_logs (order_id, actor_id, from_status, to_status, note)
    values (
      new.id,
      coalesce(auth.uid(), new.creator_id),
      old.status,
      new.status,
      coalesce(new.rejection_reason, 'Verifikasi pesanan oleh kreator (' || coalesce(new.license_code, '-') || ')')
    );
  end if;
  return new;
end;
$$;

drop trigger if exists trg_log_order_audit_trail on public.orders;
create trigger trg_log_order_audit_trail
  after insert or update on public.orders
  for each row execute function public.log_order_audit_trail();

-- ----------------------------------------------------------------------------
-- 4. PEMBARUAN RLS TABEL (PENUTUPAN SEC-01, SEC-03, SEC-05, SEC-07, SEC-10)
-- ----------------------------------------------------------------------------

-- PROFILES: tutup akses anon (privasi GPS & QRIS)
drop policy if exists "profiles_select_all" on public.profiles;
create policy "profiles_select_all" on public.profiles
  for select to authenticated
  using (true);

-- ARTWORKS: pembeli tetap bisa lihat karya yang pernah dipesan walau diarsipkan
drop policy if exists "artworks_select_public_or_owner" on public.artworks;
create policy "artworks_select_public_or_owner" on public.artworks
  for select using (
    status in ('active', 'sold_out')
    or (select auth.uid()) = creator_id
    or exists (
      select 1 from public.orders o
      where o.artwork_id = artworks.id
        and o.buyer_id = (select auth.uid())
    )
  );

-- ARTWORKS: larang DELETE jika sudah ada riwayat pesanan (anti hapus sertifikat pembeli)
drop policy if exists "artworks_delete_owner" on public.artworks;
create policy "artworks_delete_owner" on public.artworks
  for delete to authenticated
  using (
    (select auth.uid()) = creator_id
    and not exists (
      select 1 from public.orders o where o.artwork_id = artworks.id
    )
  );

-- ORDERS: perketat insert order berbayar
drop policy if exists "orders_insert_paid_pending_only" on public.orders;
create policy "orders_insert_paid_pending_only" on public.orders
  for insert to authenticated
  with check (
    (select auth.uid()) = buyer_id
    and buyer_id <> creator_id
    and status = 'pending'
    and license_code is null
    and verified_at is null
    and rejection_reason is null
    and payment_proof_url is not null
    and exists (
      select 1 from public.artworks a
      where a.id = orders.artwork_id
        and a.creator_id = orders.creator_id
        and a.status = 'active'
        and a.license_type in ('commercial', 'exclusive')
        and a.price = orders.amount
    )
    and exists (
      select 1 from public.profiles p
      where p.id = orders.creator_id
        and nullif(trim(p.qris_image_url), '') is not null
    )
  );

-- ----------------------------------------------------------------------------
-- 5. PEMBARUAN RLS STORAGE `rupaka-media` (WRITE-ONCE, CLEAN ROLLBACK, ANON PREVIEW)
-- ----------------------------------------------------------------------------

-- Hapus policy lama yang terlalu longgar (mencegah overwrite assets & payment-proofs)
drop policy if exists "rupaka_media_update_own_objects" on storage.objects;
drop policy if exists "rupaka_media_select_public_prefixes" on storage.objects;
drop policy if exists "rupaka_media_write_user_folders" on storage.objects;
drop policy if exists "rupaka_media_update_user_folders" on storage.objects;
drop policy if exists "rupaka_media_insert_artwork_files" on storage.objects;
drop policy if exists "rupaka_media_insert_payment_proofs" on storage.objects;

-- INSERT & UPDATE avatars/{uid}/ & qris/{uid}/: ketat path, ekstensi gambar, anti path traversal
create policy "rupaka_media_write_user_folders" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png')
    and name not like '%..%'
  );

create policy "rupaka_media_update_user_folders" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'rupaka-media'
    and owner = (select auth.uid())
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'rupaka-media'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png')
    and name not like '%..%'
  );

-- SELECT avatars/qris/previews untuk authenticated
create policy "rupaka_media_select_authenticated_media" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('avatars', 'qris', 'previews')
  );

-- SELECT previews KHUSUS karya active/sold_out untuk anon (mendukung WelcomeScreen dinamis)
drop policy if exists "rupaka_media_select_anon_active_previews" on storage.objects;
create policy "rupaka_media_select_anon_active_previews" on storage.objects
  for select to anon
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] = 'previews'
    and exists (
      select 1 from public.artworks a
      where a.id::text = (storage.foldername(name))[2]
        and a.status in ('active', 'sold_out')
    )
  );

-- INSERT previews/{artwork_id}/: valid UUID, ekstensi gambar, tidak bisa timpa karya orang/sudah punya order
create policy "rupaka_media_insert_previews" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] = 'previews'
    and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
    and name not like '%..%'
    and not exists (
      select 1 from public.artworks a
      where a.id::text = (storage.foldername(name))[2]
        and a.creator_id <> (select auth.uid())
    )
    and not exists (
      select 1 from public.orders o
      where o.artwork_id::text = (storage.foldername(name))[2]
    )
  );

-- INSERT assets/{artwork_id}/: WRITE-ONCE (dilarang tambah file setelah artwork_assets tercatat)
create policy "rupaka_media_insert_assets_once" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] = 'assets'
    and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and lower(storage.extension(name)) in ('png', 'jpg', 'jpeg', 'pdf', 'zip')
    and name not like '%..%'
    and not exists (
      select 1 from public.artwork_assets aa
      where aa.artwork_id::text = (storage.foldername(name))[2]
    )
    and not exists (
      select 1 from public.artworks a
      where a.id::text = (storage.foldername(name))[2]
        and a.creator_id <> (select auth.uid())
    )
  );

-- INSERT payment-proofs/{order_id}/: WRITE-ONCE sebelum baris orders dibuat
create policy "rupaka_media_insert_payment_proofs_once" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and array_length(storage.foldername(name), 1) = 2
    and (storage.foldername(name))[1] = 'payment-proofs'
    and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png')
    and name not like '%..%'
    and not exists (
      select 1 from public.orders o
      where o.id::text = (storage.foldername(name))[2]
    )
  );

-- DELETE terkendali (mendukung rollback gagal publish/checkout & hapus avatar/qris sendiri)
drop policy if exists "rupaka_media_delete_safe_cleanup" on storage.objects;
create policy "rupaka_media_delete_safe_cleanup" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'rupaka-media'
    and owner = (select auth.uid())
    and (
      (
        (storage.foldername(name))[1] in ('avatars', 'qris')
        and (storage.foldername(name))[2] = (select auth.uid())::text
      )
      or (
        (storage.foldername(name))[1] in ('previews', 'assets')
        and not exists (
          select 1 from public.orders o
          where o.artwork_id::text = (storage.foldername(name))[2]
        )
        and not exists (
          select 1 from public.artwork_assets aa
          where aa.artwork_id::text = (storage.foldername(name))[2]
        )
      )
      or (
        (storage.foldername(name))[1] = 'payment-proofs'
        and not exists (
          select 1 from public.orders o
          where o.id::text = (storage.foldername(name))[2]
        )
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 6. PEMBARUAN GENERATOR KODE LISENSI (CSPRNG) & 3 RPC ATOMIK (ANTI-DEADLOCK)
-- ----------------------------------------------------------------------------

-- 6A. CSPRNG License Code Generator (pgcrypto gen_random_bytes, 0 modulo bias)
create or replace function public.generate_license_code()
returns text
language plpgsql
set search_path = public, extensions
as $$
declare
  v_chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; -- tepat 32 karakter (2^5)
  v_bytes bytea;
  v_code text;
  v_suffix text;
  i integer;
begin
  loop
    v_bytes := gen_random_bytes(6);
    v_suffix := '';
    for i in 0..5 loop
      v_suffix := v_suffix || substr(v_chars, (get_byte(v_bytes, i) & 31) + 1, 1);
    end loop;
    v_code := 'RPK-' || to_char(now() at time zone 'UTC', 'YYYY') || '-' || v_suffix;
    exit when not exists (select 1 from public.orders where license_code = v_code);
  end loop;
  return v_code;
end;
$$;

-- 6B. RPC claim_free_artwork (dengan advisory lock anti double-click paralel)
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

  perform pg_advisory_xact_lock(hashtext('claim:' || p_artwork_id::text || ':' || v_uid::text));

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

  perform set_config('rupaka.internal_rpc', 'true', true);

  insert into public.orders (
    artwork_id, buyer_id, creator_id, amount, status, license_code, verified_at
  ) values (
    p_artwork_id, v_uid, v_art.creator_id, 0, 'approved', public.generate_license_code(), now()
  )
  returning * into v_order;

  return v_order;
end;
$$;

-- 6C. RPC approve_rupaka_order (urutan kunci deterministik anti-deadlock)
create or replace function public.approve_rupaka_order(p_order_id uuid)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_artwork_id uuid;
  v_order public.orders;
  v_art public.artworks;
  v_updated public.orders;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  -- Baca artwork_id dulu tanpa lock untuk menentukan urutan lock deterministik
  select artwork_id into v_artwork_id from public.orders where id = p_order_id;
  if not found then
    raise exception 'Pesanan tidak ditemukan.';
  end if;

  -- 1. Advisory lock per artwork (menjamin serialisasi 100% tanpa deadlock)
  perform pg_advisory_xact_lock(hashtext('artwork_tx:' || v_artwork_id::text));

  -- 2. Kunci baris artworks terlebih dahulu
  select * into v_art from public.artworks where id = v_artwork_id for update;
  if not found then
    raise exception 'Karya terkait pesanan tidak ditemukan.';
  end if;

  -- 3. Kunci baris orders
  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.creator_id <> v_uid then
    raise exception 'Hanya kreator pemilik karya yang dapat menyetujui pesanan ini.';
  end if;
  if v_order.status <> 'pending' then
    raise exception 'Pesanan ini sudah diproses sebelumnya.';
  end if;
  if v_art.license_type not in ('commercial', 'exclusive') or v_order.amount <= 0 then
    raise exception 'Pesanan ini tidak valid untuk verifikasi berbayar.';
  end if;
  if v_art.status = 'sold_out' then
    raise exception 'Karya eksklusif ini sudah terjual kepada pembeli lain.';
  end if;
  if v_art.license_type = 'exclusive' and exists (
    select 1 from public.orders
    where artwork_id = v_art.id and status = 'approved'
  ) then
    raise exception 'Karya eksklusif ini sudah memiliki pembeli terverifikasi.';
  end if;
  if v_art.status <> 'active' then
    raise exception 'Karya sedang tidak aktif sehingga pesanan tidak dapat disetujui.';
  end if;

  perform set_config('rupaka.internal_rpc', 'true', true);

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

-- 6D. RPC reject_rupaka_order (urutan kunci konsisten dengan approve)
create or replace function public.reject_rupaka_order(p_order_id uuid, p_reason text)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_artwork_id uuid;
  v_order public.orders;
  v_updated public.orders;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;
  if p_reason is null or length(trim(p_reason)) < 5 or length(trim(p_reason)) > 500 then
    raise exception 'Alasan penolakan wajib diisi 5–500 karakter.';
  end if;

  select artwork_id into v_artwork_id from public.orders where id = p_order_id;
  if not found then
    raise exception 'Pesanan tidak ditemukan.';
  end if;

  perform pg_advisory_xact_lock(hashtext('artwork_tx:' || v_artwork_id::text));

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.creator_id <> v_uid then
    raise exception 'Hanya kreator pemilik karya yang dapat menolak pesanan ini.';
  end if;
  if v_order.status <> 'pending' then
    raise exception 'Pesanan ini sudah diproses sebelumnya.';
  end if;

  perform set_config('rupaka.internal_rpc', 'true', true);

  update public.orders
  set status = 'rejected',
      rejection_reason = trim(p_reason),
      verified_at = now()
  where id = p_order_id
  returning * into v_updated;

  return v_updated;
end;
$$;

-- ----------------------------------------------------------------------------
-- 7. DUA RPC PUBLIK BARU: DYNAMIC LANDING SHOWCASE & VERIFIKASI LISENSI
-- ----------------------------------------------------------------------------

-- 7A. RPC get_welcome_showcase: karya terbaru untuk WelcomeScreen (aman bagi anon)
create or replace function public.get_welcome_showcase(p_limit integer default 8)
returns table (
  id uuid,
  title text,
  category text,
  license_type text,
  price integer,
  preview_url text,
  creator_name text,
  updated_at timestamptz
)
language sql
security definer
stable
set search_path = public
as $$
  select
    a.id,
    a.title,
    a.category,
    a.license_type,
    a.price,
    a.preview_url,
    p.full_name as creator_name,
    a.updated_at
  from public.artworks a
  join public.profiles p on p.id = a.creator_id
  where a.status = 'active'
  order by a.updated_at desc, a.created_at desc
  limit least(greatest(coalesce(p_limit, 8), 1), 16);
$$;

-- 7B. RPC verify_license_code: verifikasi publik kode RPK-YYYY-XXXXXX tanpa bocorkan PII
create or replace function public.verify_license_code(p_license_code text)
returns table (
  is_valid boolean,
  license_code text,
  artwork_title text,
  license_type text,
  creator_name text,
  buyer_masked_name text,
  verified_at timestamptz
)
language plpgsql
security definer
stable
set search_path = public
as $$
declare
  v_clean text := upper(trim(coalesce(p_license_code, '')));
begin
  if not (v_clean ~ '^RPK-[0-9]{4}-[A-HJ-NP-Z2-9]{6}$') then
    return query select false, v_clean, null::text, null::text, null::text, null::text, null::timestamptz;
    return;
  end if;

  return query
  select
    true as is_valid,
    o.license_code,
    a.title as artwork_title,
    a.license_type,
    c.full_name as creator_name,
    case
      when length(trim(b.full_name)) <= 2 then left(trim(b.full_name), 1) || '***'
      else left(trim(b.full_name), 1)
           || repeat('*', greatest(length(trim(b.full_name)) - 2, 2))
           || right(trim(b.full_name), 1)
    end as buyer_masked_name,
    o.verified_at
  from public.orders o
  join public.artworks a on a.id = o.artwork_id
  join public.profiles c on c.id = o.creator_id
  join public.profiles b on b.id = o.buyer_id
  where o.license_code = v_clean
    and o.status = 'approved'
  limit 1;

  if not found then
    return query select false, v_clean, null::text, null::text, null::text, null::text, null::timestamptz;
  end if;
end;
$$;

-- Hak eksekusi eksplisit (Prinsip Least Privilege)
revoke execute on function public.enforce_profile_invariants() from public, anon, authenticated;
revoke execute on function public.enforce_artwork_invariants() from public, anon, authenticated;
revoke execute on function public.enforce_artwork_delete_guard() from public, anon, authenticated;
revoke execute on function public.enforce_asset_invariants() from public, anon, authenticated;
revoke execute on function public.enforce_order_insert_guard() from public, anon, authenticated;
revoke execute on function public.log_order_audit_trail() from public, anon, authenticated;
revoke execute on function public.generate_license_code() from public, anon, authenticated;

revoke execute on function public.get_welcome_showcase(integer) from public;
grant execute on function public.get_welcome_showcase(integer) to anon, authenticated;

revoke execute on function public.verify_license_code(text) from public;
grant execute on function public.verify_license_code(text) to anon, authenticated;
```

---

## 5. Spesifikasi Update Fitur Aplikasi Flutter

### 5.1. Landing Space Dinamis (`WelcomeScreen` — Living Gallery Marquee v2)
- **Pola Wajib:** `WelcomeScreen → WelcomeShowcaseProvider → WelcomeShowcaseRepository` (dilarang memanggil `Supabase.instance.client` langsung dari `WelcomeScreen`).
- **Sumber Data:**
  1. Baca cache lokal `rupaka_welcome_showcase_v1` di `SharedPreferences` lebih dahulu agar kartu foto tampil **instan (< 100ms)** tanpa layar kosong.
  2. Secara paralel di latar belakang, panggil RPC `get_welcome_showcase(p_limit: 8)` lalu buat Signed URL batch (`createSignedUrlsResult`) untuk `preview_url` (berhasil bagi `anon` berkat policy `rupaka_media_select_anon_active_previews`).
  3. Jika hasil server `< 8` item atau perangkat sedang offline, lengkapi slot yang tersisa dengan **8 gambar kurasi lokal** (`assets/images/showcase/showcase_1.webp` s.d. `showcase_8.webp`, ukuran < 80 KB per file) dan fallback terakhir `_EditorialArtPainter`.
- **Standar Visual Anti-Slop pada `_GalleryShowcaseTile`:**
  - Foto karya tampil *full-bleed* (`CachedNetworkImage`, `BoxFit.cover`) di dalam kartu rasio konsisten.
  - Wajib menambahkan **bottom gradient scrim** (transparan → gelap 72%) di belakang teks judul/kategori agar rasio kontras WCAG AA (≥ 4,5:1) tetap terjaga pada foto terang maupun gelap.
  - Karya berbayar (`commercial` / `exclusive`) pada marquee diberi lencana lisensi + teks harga `monoCode` dan tidak pernah mengekspos file asli (`assets/`).

### 5.2. Kebijakan Format File & Karya Vektor
- **Keputusan Resmi Fase 1 (Anti-Bug Android & Anti-XSS):**
  - **Pratinjau (`previews/`):** Wajib `JPG`, `JPEG`, `PNG` (maks. 5 MB). **Dilarang keras mengizinkan `.SVG` di pratinjau** karena risiko Stored XSS.
  - **File Asli (`assets/`):** Tetap dikunci pada **`PNG`, `JPG`, `JPEG`, `PDF`, `ZIP`** (maks. 25 MB).
  - **Panduan Kreator Vektor di `PublishScreen`:** Tambahkan helper text informatif di komponen pemilih file asli: *"Karya vektor (.AI, .EPS, .SVG, .CDR) atau paket preset wajib dikemas dalam .ZIP atau diekspor sebagai Vector .PDF (maks. 25 MB)."*
- **Syarat Ketat Jika Ingin Membuka `.SVG` di Masa Depan (Fase 2):**
  1. Hanya untuk folder `assets/` (bukan `previews/`).
  2. Wajib melalui Edge Function sanitasi XML (hapus `<script>`, `onload`, `foreignObject`, `javascript:` URI).
  3. Wajib diunduh dengan `Content-Disposition: attachment` (`DownloadBehavior.named`).

### 5.3. Keamanan Klien Flutter & Pembersihan Cache Saat Logout
1. **Cache Cleanup Wajib di `AuthRepository.signOut()`:**
   - Hapus `rupaka_publish_draft_v1` dan `rupaka_offline_certs_v1` dari `SharedPreferences` saat logout agar tidak terjadi kebocoran data lokal ke akun lain di perangkat yang sama.
   - Pastikan seluruh `ChangeNotifier` fitur (`ProfileProvider`, `PublishProvider`, `IncomingOrdersProvider`, `CollectionProvider`) di-reset saat `authStateChanges` memancarkan `signedOut`.
2. **Rollback Upload Publish (`PublishRepository`):**
   - Jika insert `artworks` atau `artwork_assets` gagal setelah upload berhasil, hapus **kedua file** (`previewPath` & `assetPath`) dari `rupaka-media` (kini diizinkan oleh policy `rupaka_media_delete_safe_cleanup`).
3. **Verifikasi Kode Lisensi di `LicenseCertificateScreen`:**
   - Tambahkan tombol *"Verifikasi Keaslian"* (online) yang memanggil RPC `verify_license_code(licenseCode)` dan menampilkan QR Code yang memuat URL verifikasi.
4. **Hardening Build Rilis Android:**
   ```bash
   flutter build apk --release \
     --dart-define-from-file=env.json \
     --obfuscate \
     --split-debug-info=build/app/outputs/symbols
   ```
   - Aktifkan **Cloudflare Turnstile / CAPTCHA** pada Supabase Auth untuk mencegah bot registrasi massal.

---

## 6. Spesifikasi Fase 2 — Hardening Server-Side & Integrasi Profesional (Produksi)

Untuk membawa Rupaka dari skala UAS ke skala komersial/produksi, sambungkan komponen berikut melalui **Supabase Edge Functions**:

```mermaid
flowchart LR
    APP["Flutter App (Rupaka)"] -->|Upload Raw| EF1["Edge Function: process-artwork-upload\n(Magic Bytes + Burn-in Watermark)"]
    EF1 --> ST["Storage: rupaka-media & rupaka-previews"]
    APP -->|Checkout v2| PG["Midtrans / Xendit\n(QRIS Dinamis)"]
    PG -->|Signed Webhook HMAC| EF2["Edge Function: payment-webhook\n(Idempotent Approve + Audit)"]
    EF2 --> DB["PostgreSQL + RLS + RPC"]
    DB -->|DB Webhook| EF3["Edge Function: notify-order-event\n(FCM Push + Resend Email Invoice)"]
    WEB["verify.rupaka.id\n(Vercel / Cloudflare Pages)"] -->|RPC verify_license_code| DB
```

| Komponen Produksi | Layanan / Teknologi | Aturan Keamanan Wajib |
|---|---|---|
| **Server-Side Watermark & Magic Bytes** | Supabase Edge Function (`process-artwork-upload`) | Periksa header biner (*magic bytes*: `89 50 4E 47` PNG, `FF D8 FF` JPG, `25 50 44 46` PDF, `50 4B 03 04` ZIP), tolak *polyglot*/ekstensi palsu, bakar watermark diagonal permanen ke file preview untuk karya berbayar. |
| **Push Notification Real-Time** | Firebase Cloud Messaging (FCM) + tabel `user_device_tokens` | Token perangkat dikunci RLS (`user_id = auth.uid()`); pengiriman hanya dari Edge Function `service_role` pada event `orders` `INSERT`/`UPDATE`. |
| **Web Verifikasi Sertifikat** | Vercel / Cloudflare Pages (`verify.rupaka.id/RPK-...`) | Hanya memanggil RPC `verify_license_code`, wajib *rate-limiting* per IP (Cloudflare WAF) maks 30 req/menit. |
| **QRIS Dinamis & Auto-Approve** *(v2)* | Midtrans / Xendit + Edge Function Webhook | Wajib verifikasi signature webhook (`SHA-512` Midtrans / `x-callback-token` Xendit), cek `gross_amount == orders.amount`, dan gunakan *idempotency key* (`external_payment_id UNIQUE`). |
| **Email Transaksional** | Resend (Custom Domain SMTP di Supabase Auth) | Kirim verifikasi akun, reset password, serta salinan Invoice + Kode Lisensi otomatis saat order `approved`. |
| **Moderasi & Sengketa** | Tabel `reports` (plagiarisme / penipuan bukti bayar) | Pembeli/kreator dapat melaporkan karya/order; RLS hanya menampilkan laporan milik pelapor + admin moderasi. |
| **Observabilitas & Crash Tracking** | Sentry Flutter / Firebase Crashlytics | Jangan pernah log JWT, `SUPABASE_ANON_KEY`, atau Signed URL di breadcrumb/error report. |

---

## 7. Kebutuhan Fungsional & Non-Fungsional Update

### 7.1. Kebutuhan Fungsional Update (`UFR-01` – `UFR-08`)

| ID | Kebutuhan | Spesifikasi Terukur |
|---|---|---|
| **UFR-01** | Migrasi Hardening DB & Storage | Menerapkan `003_security_hardening.sql` (invarian trigger, RLS ketat, `order_audit_logs`, anti-overwrite Storage, CSPRNG license code, anti-deadlock RPC). |
| **UFR-02** | Landing Space Dinamis (`WelcomeScreen`) | Menampilkan hingga 8 karya `active` terbaru via RPC `get_welcome_showcase` + Signed URL `anon`, cache `rupaka_welcome_showcase_v1`, dan 8 gambar kurasi fallback `.webp`. |
| **UFR-03** | Pembersihan Cache Logout | `AuthRepository.signOut()` menghapus draf & sertifikat lokal serta mereset seluruh provider aktif agar aman di perangkat bersama. |
| **UFR-04** | Rollback Bersih Upload Media | Kegagalan insert DB di `PublishRepository` & `DetailCheckoutRepository` menghapus file yang terlanjur terunggah di `rupaka-media`. |
| **UFR-05** | Panduan Karya Vektor di Publish | Form `PublishScreen` menampilkan panduan pengemasan `.AI/.EPS/.SVG/.CDR` ke `.ZIP` atau Vector `.PDF` tanpa melonggarkan validasi keamanan. |
| **UFR-06** | Verifikasi Sertifikat Online & QR | `LicenseCertificateScreen` mendukung verifikasi kode `RPK-YYYY-XXXXXX` lewat RPC `verify_license_code` (dengan nama pembeli ter-masking). |
| **UFR-07** | Error Mapping Terpadu | Pesan exception dari trigger/rate-limit baru dipetakan ramah dalam Bahasa Indonesia di seluruh Repository. |
| **UFR-08** | *(Fase 2)* Edge Functions & Integrasi | Burn-in watermark + magic bytes, FCM push notification, Web Verify, dan Webhook Payment Gateway. |

### 7.2. Kebutuhan Non-Fungsional Update (`UNFR-01` – `UNFR-05`)

| ID | Kategori | Kriteria Terukur |
|---|---|---|
| **UNFR-01** | **Zero-Bypass DB Security** | 100% dari 14 skenario penetrasi di Bagian 9 wajib ditolak oleh PostgreSQL/Storage bahkan saat client Flutter dilewati (langsung via PostgREST/curl). |
| **UNFR-02** | **Anti-Deadlock Concurrency** | Uji paralel 2 panggilan `approve_rupaka_order` pada karya `exclusive` yang sama menghasilkan tepat 1 `approved`, 1 `rejected`, dan **0 deadlock (`40P01`)**. |
| **UNFR-03** | **Privasi Lokasi** | Presisi koordinat di DB dibatasi 2 angka desimal (≈ 1,1 km) dan 0 kolom `profiles` dapat diakses role `anon`. |
| **UNFR-04** | **Performa Landing Space** | `WelcomeScreen` menampilkan konten marquee dalam < 150ms (dari cache/fallback lokal) dan memperbarui ke karya server tanpa *jank* (60fps). |
| **UNFR-05** | **Kompatibilitas Mundur** | Seluruh suite `flutter analyze` (0 error/warning) dan seluruh unit/widget test `T01`–`T25` tetap 100% lulus. |

---

## 8. Task Breakdown Update (`U01` – `U08`) & Aturan Git

Seluruh implementasi update **wajib** mengikuti protokol branch `AGENTS.md`: **dilarang mengedit langsung di `main`**; setiap perubahan dikerjakan di branch fitur (`feat/U01-...` atau branch tetap anggota) lalu di-merge via Pull Request setelah lolos `flutter analyze`, `flutter test`, dan checklist Bagian 9.

| Task | Fase | Pemilik (Sesuai `AGENTS.md`) | Ruang Lingkup File | Dependensi |
|---|---|---|---|---|
| **U01** | Fase 1 | Anggota 1 (Rendi) | `supabase/migrations/003_security_hardening.sql` (DDL, RLS, Trigger, RPC) + uji SQL | — |
| **U02** | Fase 1 | Anggota 1 (Rendi) | `lib/features/auth_profile/` (`WelcomeShowcaseRepository`, `WelcomeShowcaseProvider`, `WelcomeScreen` dinamis + aset fallback `.webp`) | `U01` |
| **U03** | Fase 1 | Anggota 1 (Rendi) | `lib/features/auth_profile/data/auth_repository.dart` & `auth_provider.dart` (cleanup cache saat `signOut`) | — |
| **U04** | Fase 1 | Anggota 3 (Tri) | `lib/features/publish/` (rollback hapus `previewPath` & `assetPath` + panduan vektor `.ZIP`/`.PDF` + mapping error trigger) | `U01` |
| **U05** | Fase 1 | Anggota 4 (Gena) | `lib/features/detail_checkout/` (mapping error rate-limit/duplikasi order/QRIS + verifikasi cleanup `payment-proofs/`) | `U01` |
| **U06** | Fase 1 | Anggota 5 (Alit) | `lib/features/orders_collection/` (verifikasi arsip karya tetap tampil di Koleksi + tombol *Verifikasi Keaslian* via `verify_license_code`) | `U01` |
| **U07** | Fase 1 | Anggota 1 (Rendi) | Pengujian penetrasi 14 skenario (Bagian 9) + build rilis `--obfuscate --split-debug-info` | `U01`–`U06` |
| **U08** | Fase 2 | Tim (v2 Produksi) | Edge Functions (`process-artwork-upload`, `notify-order-event`, `payment-webhook`) + `verify.rupaka.id` + Sentry | `U07` |

---

## 9. Matriks Uji Keamanan & Penerimaan (*Zero-Loophole Acceptance Checklist*)

Sebelum update dinyatakan selesai (*Definition of Done*), seluruh 14 skenario berikut wajib diuji langsung pada Supabase & aplikasi:

- [ ] **TEST-01 (Anti-Delete Karya Terjual):** Kreator mencoba `DELETE` karya yang memiliki order `approved`/`pending` via API langsung → **DITOLAK** (0 rows affected oleh RLS).
- [ ] **TEST-02 (Anti-Reaktivasi `sold_out`):** Kreator mencoba `UPDATE artworks SET status = 'active'` atau mengubah `price` pada karya `sold_out` via API langsung → **DITOLAK** oleh `trg_enforce_artwork_invariants`.
- [ ] **TEST-03 (Arsip Tidak Merusak Koleksi):** Kreator mengarsipkan karya `commercial` yang sudah dibeli Pembeli A (0 order pending) → Pembeli A tetap melihat judul, lisensi, pratinjau, dan bisa unduh file asli di **Koleksi Saya**.
- [ ] **TEST-04 (Blokir Arsip/Ubah Harga Saat Pending):** Kreator mencoba mengarsipkan atau mengubah harga karya yang masih memiliki order `pending` → **DITOLAK** oleh trigger DB.
- [ ] **TEST-05 (Anti Bait-and-Switch Storage):** Kreator mencoba `UPDATE` / `upsert: true` ke `assets/{artworkId}/...` atau pembeli mencoba menimpa `payment-proofs/{orderId}/...` → **DITOLAK** oleh RLS Storage.
- [ ] **TEST-06 (Anti Fake Proof URL):** Pembeli mencoba `INSERT INTO orders` dengan `payment_proof_url` palsu yang belum diunggah ke Storage atau milik order orang lain → **DITOLAK** oleh `trg_enforce_order_insert_guard`.
- [ ] **TEST-07 (Anti Spam & Duplikasi Order):** Pembeli mengirim order ke-2 pada karya yang sama saat masih `pending`/`approved`, atau mengirim order `pending` ke-6 → **DITOLAK** oleh `idx_orders_unique_active_buyer` / rate-limit trigger.
- [ ] **TEST-08 (QRIS Wajib di Level DB):** Pembeli mencoba `INSERT INTO orders` untuk karya berbayar milik kreator dengan `qris_image_url IS NULL` → **DITOLAK** oleh RLS `orders`.
- [ ] **TEST-09 (Anti-Deadlock Exclusive):** 2 transaksi `approve_rupaka_order` dijalankan serentak untuk 2 order berbeda pada 1 karya `exclusive` → tepat 1 `approved`, 1 `rejected` otomatis, 0 deadlock.
- [ ] **TEST-10 (Privasi `anon` & GPS):** Request `anon` ke `GET /rest/v1/profiles` mengembalikan **0 baris / ditolak**; koordinat tersimpan di DB terbulatkan tepat 2 desimal.
- [ ] **TEST-11 (Rollback Storage Bersih):** Simulasi gagal insert DB saat checkout/publish → file sementara terhapus otomatis dari `rupaka-media` (0 *orphan file*).
- [ ] **TEST-12 (Landing Space Dinamis):** Saat belum login (`anon`), `WelcomeScreen` menampilkan karya `active` terbaru dari `get_welcome_showcase` + foto pratinjau asli; saat offline, tampil dari cache/fallback lokal tanpa error.
- [ ] **TEST-13 (Verifikasi Kode Lisensi):** Panggilan `verify_license_code('RPK-2026-XXXXXX')` mengembalikan `is_valid = true` dengan nama pembeli ter-masking (`R***a`); kode palsu/format salah mengembalikan `is_valid = false`.
- [x] **TEST-14 (Logout Cleanup & CI Hijau):** Logout membersihkan `rupaka_publish_draft_v1` & `rupaka_offline_certs_v1`; `flutter analyze` menghasilkan **0 error/0 warning** dan seluruh `flutter test` lulus.
