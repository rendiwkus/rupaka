-- ============================================================================
-- Rupaka — 20261217052237_harden_trigger_and_review_index.sql
-- Revoke execute trigger handle_new_user & tambah indeks idx_reviews_buyer
-- Tersinkronisasi dengan supabase_migrations.schema_migrations (version: 20261217052237)
-- ============================================================================

revoke execute on function public.handle_new_user() from public, anon, authenticated;
create index if not exists idx_reviews_buyer on public.reviews(buyer_id);
