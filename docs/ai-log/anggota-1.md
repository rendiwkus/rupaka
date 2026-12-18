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

---

### [2026-12-17] — T02 (FR-02: Welcome Screen, Login & Register Email + OAuth Google & Facebook)
- **Tujuan:** Membangun alur pembuka (`WelcomeScreen`) dan autentikasi (`LoginScreen`, `RegisterScreen`, `AuthProvider`, `AuthRepository`) dengan pola berlapis `Screen → Provider → Repository`, mendukung Email/Password dan OAuth Google & Facebook (tanpa Apple).
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md` (`FR-02`), `docs/SDD.md`, `docs/UI_UX_FLOW.md` (Layar #0–#2), `docs/prompts/prompt-anggota-1-rendi.md`
- **Prompt / Instruksi ke AI:** Mengerjakan `T02` di `lib/features/auth_profile/` tanpa pemanggilan Supabase langsung dari Screen, tanpa warna hex hardcode di UI, serta menghormati `MediaQuery.disableAnimationsOf(context)`.
- **File yang Dibuat / Diubah:**
  - `lib/features/auth_profile/data/auth_repository.dart` (Email sign-in/sign-up + `signInWithOAuth` Google/Facebook dengan `redirectTo: io.rupaka.app://login-callback/`, `signOut`, `authStateChanges`, flag `rupaka_welcome_seen_v1`, dan pemetaan error Bahasa Indonesia)
  - `lib/features/auth_profile/presentation/providers/auth_provider.dart` (`ChangeNotifier` dengan state `isLoading`, `oauthLoadingProvider`, `errorMessage`, `infoMessage`, `currentUser`)
  - `lib/features/auth_profile/presentation/widgets/rupaka_brand_mark.dart`, `auth_form_field.dart`, `oauth_button_row.dart` (2 tombol bulat `52×52dp`, celah `14dp`, Google & Facebook tanpa Apple)
  - `lib/features/auth_profile/presentation/screens/welcome_screen.dart` (splash singkat 0,9 detik → 58% Living Gallery Marquee 2 baris berlawanan arah + gradasi pudar atas/bawah + 42% panel identitas, slogan *"Karya nyata. Lisensi jelas."*, dan 2 CTA)
  - `lib/features/auth_profile/presentation/screens/login_screen.dart`, `register_screen.dart` (`Form` + `GlobalKey<FormState>`, validasi inline, toggle visibilitas password, Light/Dark Mode penuh)
  - `test/widget/auth_flow_test.dart`
- **Verifikasi:**
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **14/14** test (penolakan OAuth non-Google/Facebook, mapping error Bahasa Indonesia, persistensi `rupaka_welcome_seen_v1`, reduced motion, validasi form Login/Register, dan render Light/Dark Mode).
- **Catatan / Koreksi Manual:**
  - Menyesuaikan rasio marquee `WelcomeScreen` secara responsif pada layar pendek (< 680dp) serta mengganti footer link `Row` → `Wrap` di `LoginScreen` & `RegisterScreen` agar bebas `RenderFlex overflow` pada perangkat 375–390px dan skala teks besar.

---

### [2026-12-17] — T03 (FR-03: Navigasi Utama 4 Tab & Shared UI & Motion Kit)
- **Tujuan:** Membangun Shared UI & Motion Kit terpusat di `lib/core/widgets/`, `AppRouter` + `AppRootGate` (gerbang sesi & flag `rupaka_welcome_seen_v1`), `MainShellScreen` (Bottom Navigation 4 tab dengan placeholder modul ringan), serta menghubungkan `MultiProvider` di `lib/main.dart`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/SRS.md` (`FR-03`), `docs/SDD.md` (Bagian 6.1), `docs/UI_UX_FLOW.md` (Bagian 3 & 5), `docs/prompts/prompt-anggota-1-rendi.md`
- **Prompt / Instruksi ke AI:** Mengerjakan `T03` di `lib/core/router/`, `lib/core/widgets/`, dan `lib/main.dart`, lalu melakukan audit anti-slop terhadap `AGENTS.md` dan `docs/UI_UX_FLOW.md`.
- **File yang Dibuat / Diubah:**
  - `lib/core/widgets/rupaka_shimmer.dart` (`RupakaShimmer`, `RupakaShimmerBox`, `ExploreGridSkeleton`, `DetailSkeleton`, `OrderListSkeleton`)
  - `lib/core/widgets/rupaka_button.dart` (`RupakaButton` `minHeight: 48`, built-in inline loading spinner, scale `0.97`, `HapticFeedback.lightImpact()`)
  - `lib/core/widgets/rupaka_overlays.dart` (`showRupakaSheet`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox` dengan `InteractiveViewer` + dukungan watermark)
  - `lib/core/widgets/watermark_overlay.dart` (`WatermarkOverlay` diagonal `"RUPAKA • PREVIEW"`)
  - `lib/core/widgets/license_badge.dart` (`LicenseBadge` & `LicenseBadge.fromCode`)
  - `lib/core/widgets/offline_banner.dart` (`OfflineBanner` collapsible `AnimatedSize` + `AnimatedOpacity`)
  - `lib/core/widgets/rupaka_state_views.dart` (`RupakaEmptyState`, `RupakaErrorView`)
  - `lib/core/router/app_router.dart` (`AppRoutes`, `AppRouter`, `AppRootGate`)
  - `lib/core/router/main_shell_screen.dart` (Bottom Navigation 4 tab: Explore, Publish, Aktivitas, Profil)
  - `lib/main.dart` (`MultiProvider` untuk `ThemeProvider` & `AuthProvider` + `AppTheme.light()` / `AppTheme.dark()`)
  - Penyelarasan tombol CTA di `welcome_screen.dart`, `login_screen.dart`, `register_screen.dart` agar memakai `RupakaButton`
  - `test/widget/shared_kit_navigation_test.dart`, `test/widget_test.dart`
- **Verifikasi:**
  - Audit otomatis regex pada seluruh `lib/**/*.dart`: 0 warna hex hardcode di luar `lib/core/theme/app_colors.dart`, 0 pemanggilan `Supabase.instance.client` di luar `lib/core/config/supabase_config.dart`.
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **17/17** test (unit fondasi + flow auth + Shared UI Kit + `AppRootGate` + navigasi 4 tab + toggle tema).
- **Catatan / Koreksi Manual:**
  - `AppRootGate` mengelola peralihan Welcome → Login/Register di dalam root widget sehingga transisi otomatis menuju `MainShellScreen` saat callback OAuth/login berhasil selalu reaktif tanpa tertimpa route stack.
  - Membungkus `SwitchListTile` di tab Profil placeholder dengan `Material` agar efek ripple ink tidak tertutup `DecoratedBox` (aturan Flutter 3.50).

---

### [2026-12-17] — Setup Supabase Live Project (`Rupaka`) & Hardening Advisor
- **Tujuan:** Memprovisi project Supabase live `Rupaka`, menerapkan seluruh DDL + RLS + Storage bucket privat + 3 RPC atomik + trigger `on_auth_user_created`, mengecek Security/Performance Advisors, dan membuat file lokal `env.json` (gitignored).
- **Tindakan pada Supabase Cloud:**
  - Mem-pause project lama `KosFinder` (`vmsiwvbqllmpetujumze`) karena kuota Free plan (2 project aktif) penuh.
  - Membuat project baru `Rupaka` (`iylszlfguqjdbtzhpybl`) pada organisasi `project baru` di region `ap-southeast-1` (Singapore, PostgreSQL 17.12).
  - Menerapkan 3 migrasi: `initial_schema`, `rls_and_rpc`, dan `harden_trigger_and_review_index`.
  - Verifikasi langsung: 5 tabel aktif dengan RLS, bucket privat `rupaka-media` terbentuk, 5 fungsi (`claim_free_artwork`, `approve_rupaka_order`, `reject_rupaka_order`, `generate_license_code`, `handle_new_user`) dan trigger `on_auth_user_created` aktif, serta uji `generate_license_code()` menghasilkan format `RPK-2026-XXXXXX`.
  - Hardening advisor: mencabut `EXECUTE` pada `handle_new_user()` dari `public`/`anon`/`authenticated` (warning anon `SECURITY DEFINER` turun ke 0) dan menambahkan indeks `idx_reviews_buyer`.
  - Membuat `env.json` lokal (terverifikasi masuk `.gitignore:51`, tidak pernah di-commit).
- **Perbaikan Build Android (AGP 9 / Flutter 3.50):**
  - Mengatasi error `:file_picker:checkDebugAarMetadata` (`compileSdk 34 < 36` terhadap `:flutter_plugin_android_lifecycle`) dengan menambahkan penyesuaian `compileSdk >= 36` menggunakan AGP Variant API (`LibraryAndroidComponentsExtension.finalizeDsl`) pada `android/build.gradle.kts`.
  - Verifikasi: `flutter build apk --debug --dart-define-from-file=env.json` berhasil membangun `build\app\outputs\flutter-apk\app-debug.apk` (exit code 0).

---

### [2026-12-17] — T04 (FR-04: Profil Pengguna, Unggah QRIS & Toggle Light/Dark Mode)
- **Tujuan:** Membangun modul profil pengguna & QRIS kreator (`ProfileRepository`, `ProfileProvider`, `ProfileScreen`, `QrisSetupScreen`) dengan pola `Screen → Provider → Repository`, toggle tema Light/Dark instan, unggah avatar & QRIS ke bucket privat `rupaka-media`, serta integrasi ke `MainShellScreen`, `AppRouter`, dan `MultiProvider`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md` (`FR-04`), `docs/SDD.md`, `docs/UI_UX_FLOW.md` (Layar #3 & #4), `docs/prompts/prompt-anggota-1-rendi.md`
- **Prompt / Instruksi ke AI:** Mengerjakan `T04` di `lib/features/auth_profile/`, `lib/core/router/`, dan `lib/main.dart` dengan bingkai QRIS putih murni `#FFFFFF` (padding `12dp`) di Light & Dark Mode.
- **File yang Dibuat / Diubah:**
  - `lib/features/auth_profile/data/profile_repository.dart` (`fetchProfile`, `updateProfile`, `uploadAvatar` ke `avatars/{uid}/`, `uploadQris` ke `qris/{uid}/`, dan Signed URL privat/eksternal)
  - `lib/features/auth_profile/presentation/providers/profile_provider.dart` (`ChangeNotifier` untuk profil, avatar, pratinjau/simpan QRIS, dan reset state saat logout)
  - `lib/features/auth_profile/presentation/screens/profile_screen.dart` (avatar + picker via `showRupakaSheet`, form edit profil, Switch Dark Mode instan via `ThemeProvider.toggleTheme()`, kartu status QRIS, pintasan Karyaku & Tentang Rupaka, serta Keluar dengan `showRupakaDialog`)
  - `lib/features/auth_profile/presentation/screens/qris_setup_screen.dart` (bingkai QRIS putih `#FFFFFF` + padding `12dp` di Light/Dark Mode, lightbox zoom, pilih gambar ≤ 5 MB, simpan dengan `RupakaButton` + `showRupakaSnackBar`)
  - `lib/core/router/main_shell_screen.dart`, `lib/core/router/app_router.dart`, `lib/main.dart`
  - `test/widget/profile_qris_test.dart`, `test/widget/shared_kit_navigation_test.dart`
- **Verifikasi:**
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **19/19** test (termasuk edit profil, toggle tema instan, serta validasi bingkai putih `#FFFFFF` + padding `12dp` `QrisSetupScreen` pada Dark Mode).
- **Catatan / Koreksi Manual:**
  - Mengganti `Row` header kartu QRIS ke `Wrap` agar bebas overflow di lebar 390px dan memperluas area sentuh tombol edit avatar menjadi `48×48dp` sesuai standar aksesibilitas Android.

---

### [2026-12-17] — T05 (FR-05: Halaman About Tim & Verifikasi Build Release APK)
- **Tujuan:** Membangun `AboutScreen` (deskripsi Rupaka, versi `1.0.0`, institusi Undiksha, dan daftar 5 anggota tim + NIM + peran), menghubungkannya ke `AppRouter`, melakukan audit anti-slop final, serta memverifikasi build `app-release.apk`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md` (`FR-05`), `docs/UI_UX_FLOW.md` (Layar #5), `docs/prompts/prompt-anggota-1-rendi.md`
- **Prompt / Instruksi ke AI:** Mengerjakan penuh sisa task Anggota 1 (`T04` & `T05`) sesuai seluruh aturan `AGENTS.md` dan skill aktif (`ponytail`, `hallmark`, `ui-ux-pro-max`, `design-taste-frontend`, `supabase`).
- **File yang Dibuat / Diubah:**
  - `lib/features/auth_profile/presentation/screens/about_screen.dart` (border `1px`, divider tipis tanpa nested cards, Light/Dark Mode penuh, versi `v1.0.0`, institusi Undiksha, daftar 5 anggota tim + NIM `JetBrains Mono` + peran)
  - `lib/core/router/app_router.dart` (menghubungkan `AppRoutes.about` ke `AboutScreen`)
  - `lib/features/auth_profile/presentation/screens/profile_screen.dart` (penyelarasan label tema aktif `Botanical Cream` / `Deep Forest Night` sesuai `app_colors.dart` & `AGENTS.md`)
  - `android/build.gradle.kts` (menyelaraskan `desugar_jdk_libs` ke `2.1.4` bagi seluruh subproject agar `generateReleaseLintModel` pada `:flutter_local_notifications` tidak gagal/konflik saat build rilis)
  - `test/widget/about_screen_test.dart`
- **Verifikasi:**
  - Audit anti-slop pada seluruh `lib/**/*.dart`: 0 warna hex hardcode di luar `lib/core/theme/app_colors.dart`, 0 pemanggilan Supabase dari Screen/Widget (terisolasi di `supabase_config.dart`, `auth_repository.dart`, `profile_repository.dart`), tanpa nested cards, tanpa emoji sebagai ikon UI.
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **20/20** test.
  - Build rilis terverifikasi: `flutter build apk --release --target-platform android-arm64 --dart-define-from-file=env.json` → **`√ Built build\app\outputs\flutter-apk\app-release.apk (19.0MB)`**.
- **Catatan / Koreksi Manual:**
  - Artifact SDK lokal `android-arm-release\windows-x64\gen_snapshot.exe` (32-bit) belum terunduh lengkap di mesin lokal sehingga build rilis diverifikasi pada `android-arm64` (standar perangkat Android 64-bit modern); jika butuh fat APK 32-bit + 64-bit, jalankan `flutter precache --android --force` saat online lalu jalankan `flutter build apk --release --dart-define-from-file=env.json`.


---

### [2026-12-18] — U01, U02, U03 & Koreksi Nama Tim (Security Hardening, Dynamic Welcome Space & Logout Cache Cleanup)
- **Tujuan:** Menutup 14 celah keamanan & invarian bisnis di PostgreSQL/Storage (`U01`), menghubungkan *Landing Space* `WelcomeScreen` ke karya terbaru dari Supabase beserta 4 foto kurasi fallback (`U02`), membersihkan cache privat saat logout (`U03`), serta mengoreksi penulisan nama **Kadek Brillianta Prawira Arta** di aplikasi & dokumen.
- **Dokumen Acuan:** `AGENTS.md`, `docs/UPDATE_SPEC.md`, `supabase/README.md`
- **File yang Dibuat / Diubah:**
  - `supabase/migrations/20261218144500_security_hardening.sql` (Task `U01`: `order_audit_logs`, trigger invarian `profiles`/`artworks`/`artwork_assets`/`orders`, anti-delete karya terjual, pembulatan GPS 2 desimal, write-once Storage `assets/` & `payment-proofs/`, `DELETE` rollback aman, `SELECT` `previews/` untuk `anon`, CSPRNG `generate_license_code()`, anti-deadlock RPC, serta 2 RPC publik `get_welcome_showcase` & `verify_license_code`)
  - `lib/core/constants/app_constants.dart`, `pubspec.yaml`, `assets/images/showcase/*.jpg` (4 aset kurasi ringan 800×600)
  - `lib/features/auth_profile/data/welcome_showcase_repository.dart`, `lib/features/auth_profile/presentation/providers/welcome_showcase_provider.dart`, `lib/features/auth_profile/presentation/screens/welcome_screen.dart` (Task `U02`)
  - `lib/features/auth_profile/data/auth_repository.dart`, `lib/features/auth_profile/presentation/providers/auth_provider.dart`, `lib/core/router/app_router.dart` (Task `U03`)
  - `lib/features/auth_profile/presentation/screens/about_screen.dart`, `test/widget/about_screen_test.dart`, `AGENTS.md`, `README.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/TASKS.md`, `docs/ai-log/anggota-2.md`, `docs/prompts/prompt-anggota-1-rendi.md`, `docs/prompts/prompt-anggota-2-brilianta.md` (koreksi nama `Kadek Brillianta Prawira Arta`)
  - `test/unit/welcome_showcase_and_logout_test.dart`
- **Verifikasi:** `flutter pub get`, `flutter analyze` (0 error/warning), `flutter test` (seluruh test lulus), dan auto-deploy GitHub Actions (`Deploy Supabase Migrations` & `Flutter CI` hijau).
