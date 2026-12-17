# AI Collaboration Log — Anggota 1

- **Nama:** Rendi Wija Kusuma
- **NIM:** `2415051045`
- **Peran:** Ketua — Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About Tim & Rilis APK
- **Daftar Task:** T01–T05
- **Folder Kepemilikan:** `lib/core/, lib/models/, lib/features/auth_profile/, supabase/`

---

## Template Catatan Sesi Vibe Coding (Alur 11b)

### [YYYY-MM-DD] — [ID Task, misal: T01]
- **Tujuan:** ...
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:** ...
- **File yang Dibuat / Diubah:** ...
- **Verifikasi:** (`flutter analyze` / `flutter test` / uji Light & Dark Mode di perangkat)
- **Catatan / Koreksi Manual:** ...

---

### [2026-12-17] — T01 (FR-01: Fondasi Proyek, Tema Light/Dark, 5 Model, Services & SQL Supabase)
- **Tujuan:** Membangun fondasi proyek Rupaka (paket resmi, izin Android 13+/14+ & Deep Link OAuth, konfigurasi Supabase bebas hardcode, sistem desain Light/Dark Mode, 3 core services, 5 model Dart, serta DDL + RLS + 3 RPC atomik + trigger OAuth Supabase) agar Anggota 2–5 dapat bekerja paralel.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`, `docs/prompts/prompt-anggota-1-rendi.md`
- **Skill Aktif yang Dibaca:** `ponytail`, `hallmark`, `ui-ux-pro-max`, `design-taste-frontend`, `supabase`
- **Prompt / Instruksi ke AI:** Mengerjakan `T01` di folder kepemilikan Anggota 1 (`pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `lib/core/`, `lib/models/`, `supabase/`, `lib/main.dart`) mengikuti prinsip Ponytail & anti-slop.
- **File yang Dibuat / Diubah:**
  - `pubspec.yaml` & `pubspec.lock` (11 paket resmi Rupaka + `material_ui`)
  - `android/app/src/main/AndroidManifest.xml` & `android/app/build.gradle.kts` (izin modern tanpa `READ_MEDIA_IMAGES`, deep link `io.rupaka.app://login-callback/`, `minSdk >= 24`, core library desugaring untuk `flutter_local_notifications`)
  - `lib/core/config/env_config.dart`, `lib/core/config/supabase_config.dart`
  - `lib/core/constants/app_constants.dart`
  - `lib/core/theme/app_colors.dart`, `lib/core/theme/app_theme.dart`, `lib/core/theme/theme_provider.dart`
  - `lib/core/services/location_service.dart`, `lib/core/services/media_picker_service.dart`, `lib/core/services/local_notification_service.dart`
  - `lib/core/utils/formatters.dart`
  - `lib/models/profile_model.dart`, `artwork_model.dart`, `artwork_asset_model.dart`, `order_model.dart`, `review_model.dart`
  - `supabase/migrations/001_initial_schema.sql`, `supabase/policies/002_rls_and_rpc.sql`
  - `lib/main.dart`, `test/unit/foundation_test.dart`, `test/widget_test.dart`
- **Verifikasi:**
  - `flutter pub get` sukses (0 konflik pada Flutter 3.50.1 / Dart 3.14.0).
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **10/10** test (formatter Rupiah/jarak, Haversine, validasi media 5 MB & 25 MB, serialisasi 5 model, persistensi `ThemeProvider`, dan widget toggle tema).
- **Catatan / Koreksi Manual:**
  - Menyesuaikan import Material ke `package:material_ui/material_ui.dart` (standar Flutter 3.47+/3.50) dan parameter `publishableKey` pada `Supabase.initialize` agar 0 deprecation warning.
  - Menyertakan kebijakan RLS Storage bucket privat `rupaka-media` (termasuk `INSERT` + `SELECT` + `UPDATE`) yang mendukung urutan upload → insert pada modul Publish & Checkout tanpa melemahkan proteksi `assets/` dan `payment-proofs/`.
