-- ============================================================================
-- Rupaka — 20261218170000_phase2_production_tables.sql
-- Fase 2 (U08): Tabel user_device_tokens, reports, kolom idempotency webhook,
-- dan RPC approve_order_from_webhook khusus service_role.
-- ============================================================================

-- 1. Token perangkat FCM/Push Notification (dikunci RLS ke pemilik akun)
create table if not exists public.user_device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  token text not null check (length(trim(token)) between 16 and 512),
  platform text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, token)
);

create index if not exists idx_user_device_tokens_user
  on public.user_device_tokens (user_id);

alter table public.user_device_tokens enable row level security;

drop policy if exists "user_device_tokens_own_all" on public.user_device_tokens;
create policy "user_device_tokens_own_all" on public.user_device_tokens
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- 2. Laporan moderasi & sengketa (plagiarisme / penipuan bukti bayar)
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('artwork', 'order')),
  artwork_id uuid references public.artworks(id) on delete set null,
  order_id uuid references public.orders(id) on delete set null,
  reason text not null check (length(trim(reason)) between 10 and 1000),
  status text not null default 'open' check (status in ('open', 'reviewed', 'resolved', 'dismissed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint reports_target_exclusive check (
    not (artwork_id is not null and order_id is not null)
  )
);

create index if not exists idx_reports_reporter on public.reports (reporter_id, created_at desc);
create index if not exists idx_reports_status on public.reports (status, created_at desc);

alter table public.reports enable row level security;

drop policy if exists "reports_select_own" on public.reports;
create policy "reports_select_own" on public.reports
  for select to authenticated
  using (reporter_id = (select auth.uid()));

drop policy if exists "reports_insert_own" on public.reports;
create policy "reports_insert_own" on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and status = 'open'
    and (
      (target_type = 'artwork' and artwork_id is not null and order_id is null) or
      (target_type = 'order' and order_id is not null and artwork_id is null)
    )
  );

-- 3. Idempotency key pembayaran gateway (Midtrans / Xendit) pada tabel orders
alter table public.orders
  add column if not exists external_payment_id text;

create unique index if not exists idx_orders_external_payment_id
  on public.orders (external_payment_id)
  where external_payment_id is not null;

-- 4. RPC atomik & idempoten untuk auto-approve dari Edge Function payment-webhook
create or replace function public.approve_order_from_webhook(
  p_order_id uuid,
  p_external_payment_id text,
  p_paid_amount integer
)
returns public.orders
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ext text := nullif(trim(coalesce(p_external_payment_id, '')), '');
  v_existing public.orders;
  v_artwork_id uuid;
  v_art public.artworks;
  v_order public.orders;
  v_updated public.orders;
begin
  if v_ext is null then
    raise exception 'ID pembayaran eksternal wajib diisi.';
  end if;
  if p_paid_amount is null or p_paid_amount <= 0 then
    raise exception 'Nominal pembayaran tidak valid.';
  end if;

  select * into v_existing
  from public.orders
  where external_payment_id = v_ext
  limit 1;
  if found then
    return v_existing;
  end if;

  select artwork_id into v_artwork_id from public.orders where id = p_order_id;
  if not found then
    raise exception 'Pesanan tidak ditemukan.';
  end if;

  -- Urutan kunci deterministik identik dengan approve_rupaka_order (anti-deadlock)
  perform pg_advisory_xact_lock(hashtext('artwork_tx:' || v_artwork_id::text));

  select * into v_existing
  from public.orders
  where external_payment_id = v_ext
  limit 1;
  if found then
    return v_existing;
  end if;

  select * into v_art from public.artworks where id = v_artwork_id for update;
  if not found then
    raise exception 'Karya terkait pesanan tidak ditemukan.';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if v_order.status <> 'pending' then
    raise exception 'Pesanan sudah diproses sebelumnya.';
  end if;
  if v_art.license_type not in ('commercial', 'exclusive') or v_order.amount <= 0 then
    raise exception 'Pesanan ini tidak valid untuk verifikasi pembayaran.';
  end if;
  if p_paid_amount <> v_order.amount then
    raise exception 'Nominal pembayaran tidak sesuai dengan pesanan.';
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
      external_payment_id = v_ext,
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

revoke execute on function public.approve_order_from_webhook(uuid, text, integer)
  from public, anon, authenticated;
grant execute on function public.approve_order_from_webhook(uuid, text, integer)
  to service_role;
