# Panduan Update SQL Supabase via GitHub Actions (Gratis / Free Tier)

Repositori **Rupaka** terhubung otomatis ke proyek Supabase Cloud (`Rupaka`) menggunakan **GitHub Actions + Supabase CLI** tanpa memerlukan paket berbayar (*Supabase Pro*).

## Cara Kerja Kolaborasi Tim & AI Agent

1. **Dilarang mengubah file migrasi lama** yang sudah ter-apply di `supabase/migrations/` (`20261217051906_*`, `20261217052018_*`, `20261217052237_*`).
2. Untuk setiap perubahan tabel, RLS, trigger, indeks, atau RPC baru, buat **file SQL baru** di `supabase/migrations/` dengan format nama wajib:
   ```text
   YYYYMMDDHHMMSS_nama_perubahan_snake_case.sql
   ```
   Contoh: `20261218143000_security_hardening.sql`
3. Tulis SQL yang **idempoten** (`create table if not exists`, `drop policy if exists ...; create policy ...`, `create or replace function ...`).
4. Buat **Pull Request** ke branch `main`:
   - Workflow `.github/workflows/supabase_validate.yml` otomatis mengecek format nama file, mencegah perubahan pada migrasi lama, dan memastikan tidak ada kredensial rahasia.
5. Setelah Ketua mereview & **Merge PR ke `main`**:
   - Workflow `.github/workflows/supabase_deploy.yml` otomatis menjalankan `supabase db push` ke proyek Supabase Cloud.

## Daftar Migrasi Tersinkronisasi

| Versi (`schema_migrations`) | File | Status |
|---|---|---|
| `20261217051906` | `supabase/migrations/20261217051906_initial_schema.sql` | Applied |
| `20261217052018` | `supabase/migrations/20261217052018_rls_and_rpc.sql` | Applied |
| `20261217052237` | `supabase/migrations/20261217052237_harden_trigger_and_review_index.sql` | Applied |

## Konfigurasi GitHub Secrets (Hanya Sekali oleh Ketua)

Buka **Settings → Secrets and variables → Actions** di repo GitHub dan pastikan 3 secret berikut terisi:
- `SUPABASE_PROJECT_ID` — Reference ID proyek Supabase.
- `SUPABASE_ACCESS_TOKEN` — Personal Access Token dari [Supabase Account Tokens](https://supabase.com/dashboard/account/tokens).
- `SUPABASE_DB_PASSWORD` — Password database PostgreSQL proyek Supabase.
