-- ============================================================================
-- Rupaka — 20261218172500_fix_orders_artworks_rls_recursion.sql
-- Memutus siklus rekursi RLS (42P17) antara `public.orders` <-> `public.artworks`
-- menggunakan helper SECURITY DEFINER pada schema non-ekspos `private`.
-- ============================================================================

-- 1. Schema internal `private` (tidak diekspos oleh PostgREST /rest/v1/rpc/)
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated;

-- 2. Helper aman: cek apakah pengguna aktif (`auth.uid()`) punya riwayat order pada karya
create or replace function private.current_user_has_order_for_artwork(p_artwork_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.orders o
    where o.artwork_id = p_artwork_id
      and o.buyer_id = auth.uid()
  );
$$;

-- 3. Helper aman: cek apakah karya memiliki riwayat order apa pun (untuk blokir DELETE)
create or replace function private.artwork_has_any_order(p_artwork_id uuid)
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1 from public.orders o
    where o.artwork_id = p_artwork_id
  );
$$;

revoke execute on function private.current_user_has_order_for_artwork(uuid) from public;
revoke execute on function private.artwork_has_any_order(uuid) from public;
grant execute on function private.current_user_has_order_for_artwork(uuid) to anon, authenticated;
grant execute on function private.artwork_has_any_order(uuid) to authenticated;

-- 4. Perbarui policy `artworks` agar tidak lagi mereferensikan `public.orders` secara langsung
--    (Graf ketergantungan RLS kini 100% asiklik / DAG -> mustahil terjadi 42P17)
drop policy if exists "artworks_select_public_or_owner" on public.artworks;
create policy "artworks_select_public_or_owner" on public.artworks
  for select using (
    status in ('active', 'sold_out')
    or (select auth.uid()) = creator_id
    or private.current_user_has_order_for_artwork(id)
  );

drop policy if exists "artworks_delete_owner" on public.artworks;
create policy "artworks_delete_owner" on public.artworks
  for delete to authenticated
  using (
    (select auth.uid()) = creator_id
    and not private.artwork_has_any_order(id)
  );
