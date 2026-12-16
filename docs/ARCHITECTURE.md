# ARCHITECTURE.md — Ringkasan Cepat Arsitektur Rupaka

> Dokumen desain sistem lengkap (SQL DDL, RLS, fungsi RPC atomik, kontrak Provider/Repository, state machine, dan skema cache lokal) tersedia di **[docs/SDD.md](SDD.md)**. Dokumen ini adalah ringkasan cepat untuk referensi harian tim.

## 1. Pola Berlapis Wajib
`Screen (UI) → Provider (ChangeNotifier) → Repository (Supabase / Local Services)`

- Dilarang memanggil `Supabase.instance.client` langsung dari `Screen` atau `Widget`.
- State management tunggal: `provider` (`ChangeNotifier`), termasuk `ThemeProvider` untuk Light Mode & Dark Mode.

## 2. Ringkasan 5 Tabel PostgreSQL + 3 RPC Atomik
1. `profiles` — Profil kreator/pembeli, `qris_image_url`, `city`, `latitude`, `longitude`.
2. `artworks` — Katalog publik (`category`, `license_type`, `price`, `preview_url`, `status`).
3. `artwork_assets` — Tautan file asli (`PNG/JPG/PDF/ZIP`), **dikunci RLS** hanya untuk kreator pemilik atau pembeli `orders.status = 'approved'`.
4. `orders` — Klaim gratis & transaksi berbayar (`pending` / `approved` / `rejected`, `license_code` format `RPK-YYYY-XXXXXX`, `rejection_reason`).
5. `reviews` — *Verified Review* (`rating` 1–5, `comment`), **dikunci RLS** hanya untuk pembeli `approved` (1 ulasan per `order_id`).

**3 RPC Wajib + 1 Trigger OAuth (Anti Race Condition & Anti Bypass):**
- `claim_free_artwork(p_artwork_id)` — Klaim instan karya `personal` (Rp 0).
- `approve_rupaka_order(p_order_id)` — Persetujuan kreator + penerbitan `RPK-YYYY-XXXXXX` + otomatis ubah `exclusive` menjadi `sold_out` & tolak order `pending` lain.
- `reject_rupaka_order(p_order_id, p_reason)` — Penolakan kreator dengan alasan wajib ≥ 5 karakter.
- Trigger `on_auth_user_created` (`handle_new_user()`) — Otomatis membuat baris `profiles` saat user mendaftar via Email maupun OAuth **Google / Facebook** (Deep Link `io.rupaka.app://login-callback/`).

## 3. Storage Bucket `rupaka-media` (Privat + RLS Storage)
- `avatars/{user_id}/` (maks 5 MB)
- `qris/{user_id}/` (maks 5 MB)
- `previews/{artwork_id}/` (maks 5 MB)
- `assets/{artwork_id}/` (maks 25 MB, `PNG/JPG/PDF/ZIP`, hanya diakses lewat Signed URL 60 detik setelah lolos RLS `artwork_assets`)
- `payment-proofs/{order_id}/` (maks 5 MB, hanya pembeli & kreator terkait)

## 4. Perintah Jalankan & Build
```bash
flutter run --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```
*(Salin `env.example.json` → `env.json`; jangan pernah commit `env.json`.)*
