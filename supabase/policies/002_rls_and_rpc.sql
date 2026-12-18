-- ============================================================================
-- [ARSIP REFERENSI] — JANGAN EDIT FILE INI UNTUK UPDATE DATABASE!
-- Seluruh migrasi aktif kini dikelola otomatis lewat GitHub Actions pada folder:
--   supabase/migrations/<YYYYMMDDHHMMSS>_<nama_snake_case>.sql
-- Versi aktif dari file ini telah disinkronkan di:
--   supabase/migrations/20261217052018_rls_and_rpc.sql
-- Baca supabase/README.md sebelum membuat update SQL baru.
-- ============================================================================
-- Rupaka — 002_rls_and_rpc.sql
-- Row Level Security (5 Tabel + Storage `rupaka-media`),
-- Generator Kode Lisensi, 3 RPC Atomik, dan Trigger Auto-Create Profiles
-- Acuan: docs/SDD.md (Bagian 3.2, 3.3, dan 4)
-- ============================================================================

-- Aktifkan RLS di seluruh 5 tabel publik
alter table public.profiles enable row level security;
alter table public.artworks enable row level security;
alter table public.artwork_assets enable row level security;
alter table public.orders enable row level security;
alter table public.reviews enable row level security;

-- ----------------------------------------------------------------------------
-- 1. POLICIES: PROFILES
-- ----------------------------------------------------------------------------
drop policy if exists "profiles_select_all" on public.profiles;
create policy "profiles_select_all" on public.profiles
  for select using (true);

drop policy if exists "profiles_insert_own" on public.profiles;
create policy "profiles_insert_own" on public.profiles
  for insert to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "profiles_update_own" on public.profiles;
create policy "profiles_update_own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- ----------------------------------------------------------------------------
-- 2. POLICIES: ARTWORKS
-- ----------------------------------------------------------------------------
drop policy if exists "artworks_select_public_or_owner" on public.artworks;
create policy "artworks_select_public_or_owner" on public.artworks
  for select using (
    status in ('active', 'sold_out')
    or (select auth.uid()) = creator_id
  );

drop policy if exists "artworks_insert_owner" on public.artworks;
create policy "artworks_insert_owner" on public.artworks
  for insert to authenticated
  with check ((select auth.uid()) = creator_id);

drop policy if exists "artworks_update_owner" on public.artworks;
create policy "artworks_update_owner" on public.artworks
  for update to authenticated
  using ((select auth.uid()) = creator_id)
  with check ((select auth.uid()) = creator_id);

drop policy if exists "artworks_delete_owner" on public.artworks;
create policy "artworks_delete_owner" on public.artworks
  for delete to authenticated
  using ((select auth.uid()) = creator_id);

-- ----------------------------------------------------------------------------
-- 3. POLICIES: ARTWORK_ASSETS (KEAMANAN UTAMA FILE ASLI)
-- ----------------------------------------------------------------------------
drop policy if exists "artwork_assets_select_authorized" on public.artwork_assets;
create policy "artwork_assets_select_authorized" on public.artwork_assets
  for select to authenticated
  using (
    exists (
      select 1 from public.artworks a
      where a.id = artwork_assets.artwork_id
        and a.creator_id = (select auth.uid())
    )
    or exists (
      select 1 from public.orders o
      where o.artwork_id = artwork_assets.artwork_id
        and o.buyer_id = (select auth.uid())
        and o.status = 'approved'
    )
  );

drop policy if exists "artwork_assets_insert_creator" on public.artwork_assets;
create policy "artwork_assets_insert_creator" on public.artwork_assets
  for insert to authenticated
  with check (
    exists (
      select 1 from public.artworks a
      where a.id = artwork_assets.artwork_id
        and a.creator_id = (select auth.uid())
    )
  );

-- ----------------------------------------------------------------------------
-- 4. POLICIES: ORDERS
-- ----------------------------------------------------------------------------
drop policy if exists "orders_select_buyer_or_creator" on public.orders;
create policy "orders_select_buyer_or_creator" on public.orders
  for select to authenticated
  using (
    (select auth.uid()) = buyer_id
    or (select auth.uid()) = creator_id
  );

-- Pembeli hanya boleh insert order 'pending' untuk karya berbayar 'active'.
-- Klaim gratis WAJIB via RPC claim_free_artwork agar tidak bisa bypass status 'approved'.
drop policy if exists "orders_insert_paid_pending_only" on public.orders;
create policy "orders_insert_paid_pending_only" on public.orders
  for insert to authenticated
  with check (
    (select auth.uid()) = buyer_id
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

-- ----------------------------------------------------------------------------
-- 5. POLICIES: REVIEWS (VERIFIED REVIEW)
-- ----------------------------------------------------------------------------
drop policy if exists "reviews_select_all" on public.reviews;
create policy "reviews_select_all" on public.reviews
  for select using (true);

drop policy if exists "reviews_insert_verified_buyer" on public.reviews;
create policy "reviews_insert_verified_buyer" on public.reviews
  for insert to authenticated
  with check (
    (select auth.uid()) = buyer_id
    and exists (
      select 1 from public.orders o
      where o.id = reviews.order_id
        and o.artwork_id = reviews.artwork_id
        and o.buyer_id = (select auth.uid())
        and o.status = 'approved'
    )
  );

-- ----------------------------------------------------------------------------
-- 6. POLICIES: STORAGE BUCKET `rupaka-media` (Privat + Signed URL)
-- ----------------------------------------------------------------------------
-- avatars/{user_id}/ & qris/{user_id}/ & previews/{artwork_id}/: dibaca semua authenticated
drop policy if exists "rupaka_media_select_public_prefixes" on storage.objects;
create policy "rupaka_media_select_public_prefixes" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('avatars', 'qris', 'previews')
  );

-- avatars/{user_id}/ & qris/{user_id}/: tulis & upsert hanya oleh pemilik user_id
drop policy if exists "rupaka_media_write_user_folders" on storage.objects;
create policy "rupaka_media_write_user_folders" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "rupaka_media_update_user_folders" on storage.objects;
create policy "rupaka_media_update_user_folders" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('avatars', 'qris')
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

-- previews/{artwork_id}/ & assets/{artwork_id}/: unggah oleh kreator (aman sebelum/sesudah insert artworks)
drop policy if exists "rupaka_media_insert_artwork_files" on storage.objects;
create policy "rupaka_media_insert_artwork_files" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] in ('previews', 'assets')
    and not exists (
      select 1 from public.artworks a
      where a.id::text = (storage.foldername(name))[2]
        and a.creator_id <> (select auth.uid())
    )
  );

drop policy if exists "rupaka_media_update_own_objects" on storage.objects;
create policy "rupaka_media_update_own_objects" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'rupaka-media'
    and owner = (select auth.uid())
  )
  with check (
    bucket_id = 'rupaka-media'
    and owner = (select auth.uid())
  );

-- assets/{artwork_id}/: hanya bisa dibaca kreator pemilik atau pembeli dengan order approved
drop policy if exists "rupaka_media_select_protected_assets" on storage.objects;
create policy "rupaka_media_select_protected_assets" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] = 'assets'
    and (
      owner = (select auth.uid())
      or exists (
        select 1 from public.artworks a
        where a.id::text = (storage.foldername(name))[2]
          and a.creator_id = (select auth.uid())
      )
      or exists (
        select 1 from public.orders o
        where o.artwork_id::text = (storage.foldername(name))[2]
          and o.buyer_id = (select auth.uid())
          and o.status = 'approved'
      )
    )
  );

-- payment-proofs/{order_id}/: unggah oleh pembeli, baca hanya pembeli/kreator pesanan terkait
drop policy if exists "rupaka_media_insert_payment_proofs" on storage.objects;
create policy "rupaka_media_insert_payment_proofs" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] = 'payment-proofs'
    and not exists (
      select 1 from public.orders o
      where o.id::text = (storage.foldername(name))[2]
        and o.buyer_id <> (select auth.uid())
    )
  );

drop policy if exists "rupaka_media_select_payment_proofs" on storage.objects;
create policy "rupaka_media_select_payment_proofs" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'rupaka-media'
    and (storage.foldername(name))[1] = 'payment-proofs'
    and (
      owner = (select auth.uid())
      or exists (
        select 1 from public.orders o
        where o.id::text = (storage.foldername(name))[2]
          and (o.buyer_id = (select auth.uid()) or o.creator_id = (select auth.uid()))
      )
    )
  );

-- ----------------------------------------------------------------------------
-- 7. FUNGSI GENERATOR KODE LISENSI & 3 RPC ATOMIK
-- ----------------------------------------------------------------------------

-- Helper: Generate Kode Lisensi RPK-YYYY-XXXXXX (tanpa karakter ambigu 0/O/1/I)
create or replace function public.generate_license_code()
returns text
language plpgsql
set search_path = public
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

  -- Kunci baris artwork agar mustahil terjadi double-approval pada karya eksklusif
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

revoke execute on function public.generate_license_code() from public, anon;
revoke execute on function public.claim_free_artwork(uuid) from public, anon;
revoke execute on function public.approve_rupaka_order(uuid) from public, anon;
revoke execute on function public.reject_rupaka_order(uuid, text) from public, anon;
grant execute on function public.claim_free_artwork(uuid) to authenticated;
grant execute on function public.approve_rupaka_order(uuid) to authenticated;
grant execute on function public.reject_rupaka_order(uuid, text) to authenticated;

-- ----------------------------------------------------------------------------
-- 8. TRIGGER: Auto-Create `profiles` untuk Akun Email & OAuth (Google/Facebook)
-- ----------------------------------------------------------------------------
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
    lower(coalesce(
      nullif(trim(new.raw_user_meta_data->>'username'), ''),
      split_part(coalesce(new.email, 'user'), '@', 1)
    )),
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

revoke execute on function public.handle_new_user() from public, anon, authenticated;
