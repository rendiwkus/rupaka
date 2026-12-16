# AGENTS.md — Panduan AI Agent & Tim Rupaka

Dokumen ini adalah kontrak kerja wajib bagi seluruh anggota tim (5 orang) dan AI coding agent yang bekerja di repositori **Rupaka** (Alur 11b — Vibe Coding Terstruktur).

## 1. Sumber Kebenaran (Baca Sebelum Menulis Kode)
1. `docs/PRD.md` — Spesifikasi produk, aturan bisnis, skema data, dan kriteria penerimaan.
2. `docs/ARCHITECTURE.md` — Arsitektur berlapis, kontrak 5 tabel PostgreSQL Supabase, kebijakan RLS, dan struktur storage.
3. `docs/TASKS.md` — Pembagian 25 task (`T01`–`T25`) untuk Anggota 1–5.
4. `docs/ai-log/anggota-<1..5>.md` — Log prompt, keputusan teknis, dan verifikasi per anggota.

## 2. Aturan Arsitektur Wajib (Non-Negotiable)
- **Pola Berlapis Seragam:** `Screen → Provider (ChangeNotifier) → Repository`.
- **Dilarang keras** memanggil `Supabase.instance.client` langsung dari `Screen` atau `Widget`. Semua akses Supabase (Auth, PostgREST, Storage) hanya boleh berada di `data/*_repository.dart`.
- **State Management:** Gunakan package `provider` (`ChangeNotifier`). Jangan menambah state management lain (Bloc/Riverpod/GetX).
- **Kredensial Aman:** Semua kredensial Supabase wajib dibaca lewat `String.fromEnvironment` dengan `--dart-define-from-file=env.json`. Jangan pernah hardcode URL/key dan jangan pernah commit `env.json` (gunakan `env.example.json` sebagai contoh).
- **Prinsip Ponytail:** Tulis kode seminimal mungkin yang langsung menyelesaikan task. Jangan membuat abstraksi, factory, atau layer tambahan yang tidak diminta di `docs/ARCHITECTURE.md`.

## 3. Batas Kepemilikan Folder (Anti Konflik Git)
Setiap anggota **hanya** mengedit folder miliknya sendiri kecuali ada kesepakatan PR bersama:
- **Anggota 1 (Ketua):** `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml`
- **Anggota 2:** `lib/features/explore/`
- **Anggota 3:** `lib/features/publish/`
- **Anggota 4:** `lib/features/detail_checkout/`
- **Anggota 5:** `lib/features/orders_collection/`

## 4. Standar UI Anti-Slop (Wajib Konsisten Lintas Modul)
- Semua warna dan tipografi wajib diambil dari `lib/core/theme/app_colors.dart` dan `lib/core/theme/app_theme.dart`. Dilarang hardcode warna hex di widget fitur.
- **Dilarang:** gradien ungu-biru default AI, kartu di dalam kartu (*nested cards*), emoji sebagai pengganti ikon, serta angka/statistik palsu (dummy metrics).
- Gunakan **Material Icons** yang konsisten, border tipis (`1px`), dan hierarki tipografi yang jelas.
- Pastikan seluruh state tampil dengan benar: `loading`, `empty`, `error` (dengan tombol coba lagi), dan `offline` (pada layar yang mendukung cache lokal).

## 5. Skill Code Aktif di `.agents/skills/`
1. `ui-ux-pro-max` — Referensi sistem desain UI/UX, warna, tipografi, dan aksesibilitas mobile.
2. `design-taste-frontend` — Prinsip desain terarah dan konsisten (anti-template).
3. `hallmark` — Standar UI "made, not generated" (token ketat, anti-slop visual, satu fokus per layar).
4. `ponytail` — Disiplin pragmatic engineering (YAGNI, hindari over-engineering dan boilerplate).

## 6. Definisi Selesai (Definition of Done) Per Task
1. Kode berada di folder modul yang tepat dan mengikuti `Screen → Provider → Repository`.
2. `flutter analyze` menghasilkan **0 error** dan **0 warning** baru.
3. Minimal 1 test (unit/widget) atau verifikasi manual tercatat di `docs/ai-log/anggota-<n>.md`.
4. Dikerjakan di branch `feat/T<nomor>-<deskripsi-singkat>` dan di-merge ke `main` lewat Pull Request.
