-- ============================================================================
-- Rupaka — 20261218144500_security_hardening.sql (Task U01)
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
drop policy if exists "rupaka_media_select_authenticated_media" on storage.objects;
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
drop policy if exists "rupaka_media_insert_previews" on storage.objects;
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
drop policy if exists "rupaka_media_insert_assets_once" on storage.objects;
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
drop policy if exists "rupaka_media_insert_payment_proofs_once" on storage.objects;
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
