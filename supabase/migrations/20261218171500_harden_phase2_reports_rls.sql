-- ============================================================================
-- Rupaka — 20261218171500_harden_phase2_reports_rls.sql
-- Hardening Fase 2: Tutup celah IDOR & anti-spam pada tabel `public.reports`
-- ============================================================================

-- 1. Cegah spam laporan duplikat yang masih berstatus 'open' untuk target yang sama
create unique index if not exists idx_reports_unique_open_artwork
  on public.reports (reporter_id, artwork_id)
  where status = 'open' and artwork_id is not null;

create unique index if not exists idx_reports_unique_open_order
  on public.reports (reporter_id, order_id)
  where status = 'open' and order_id is not null;

-- 2. Perketat RLS INSERT `reports`:
--    - Laporan 'order' hanya boleh dibuat oleh buyer atau creator pesanan terkait (anti-IDOR)
--    - Laporan 'artwork' hanya untuk karya yang ada dan tampil ('active' / 'sold_out')
drop policy if exists "reports_insert_own" on public.reports;
create policy "reports_insert_own" on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and status = 'open'
    and (
      (
        target_type = 'artwork'
        and artwork_id is not null
        and order_id is null
        and exists (
          select 1 from public.artworks a
          where a.id = reports.artwork_id
            and a.status in ('active', 'sold_out')
        )
      )
      or (
        target_type = 'order'
        and order_id is not null
        and artwork_id is null
        and exists (
          select 1 from public.orders o
          where o.id = reports.order_id
            and (o.buyer_id = (select auth.uid()) or o.creator_id = (select auth.uid()))
        )
      )
    )
  );

-- 3. Rate limit laporan: maksimal 10 laporan per jam per pengguna
create or replace function public.enforce_report_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_hourly_count int;
begin
  select count(*) into v_hourly_count
  from public.reports
  where reporter_id = new.reporter_id
    and created_at > now() - interval '1 hour';

  if v_hourly_count >= 10 then
    raise exception 'Terlalu banyak laporan dikirim dalam 1 jam terakhir. Coba lagi nanti.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_enforce_report_rate_limit on public.reports;
create trigger trg_enforce_report_rate_limit
  before insert on public.reports
  for each row execute function public.enforce_report_rate_limit();

revoke execute on function public.enforce_report_rate_limit() from public, anon, authenticated;
