# Panduan Prompt Vibe Coding — Anggota 1 (Ketua)

- **Nama:** Rendi Wija Kusuma (`2415051045`)
- **Branch Tetap:** `anggota-1-rendi`
- **Peran:** Ketua — Fondasi, Auth (Welcome + Email + Google/Facebook OAuth), Navigasi + Shared UI & Motion Kit, Profil QRIS + Toggle Tema, About Tim & Rilis APK
- **Folder Kepemilikan:** `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml`
- **Status:** `T01`, `T02`, `T03` **SELESAI & SUDAH DI-MERGE KE `main`** — Lanjutkan **`T04` & `T05`**!
- **Log AI:** `docs/ai-log/anggota-1.md`

> **Jalankan 1x sebelum mulai T04/T05:** `git fetch origin && git checkout anggota-1-rendi && git pull origin main`
> **Protokol AI:** Wajib baca file aktual di `lib/core/` dan `lib/models/` terlebih dahulu sebelum menulis kode, lalu jalankan `flutter analyze` & `flutter test`.

---

## Prompt T01 — Fondasi Proyek, Tema Light/Dark, 5 Model, Services & SQL Supabase
**Jalankan dulu di terminal:** `git checkout main && git pull origin main && git checkout -b feat/T01-foundation-supabase-theme`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md, docs/SDD.md, docs/UI_UX_FLOW.md, dan docs/TASKS.md.
Gunakan prinsip ponytail (minimal, bersih, anti over-engineering) dan standar anti-slop dari hallmark & ui-ux-pro-max.

Saya Anggota 1 (Rendi Wija Kusuma - 2415051045). Kerjakan task T01 (FR-01) hanya di folder kepemilikan saya: pubspec.yaml, android/app/src/main/AndroidManifest.xml, lib/core/, lib/models/, supabase/, dan lib/main.dart.

Yang wajib dibuat di T01:
1. Perbarui pubspec.yaml dengan paket resmi di docs/PRD.md (supabase_flutter, provider, image_picker, file_picker, geolocator, shared_preferences, cached_network_image, flutter_local_notifications, google_fonts, intl, url_launcher).
2. Perbarui AndroidManifest.xml sesuai matriks izin Android 13+/14+ di docs/SRS.md (INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION, POST_NOTIFICATIONS, VIBRATE, dan intent-filter Deep Link OAuth io.rupaka.app://login-callback/ — JANGAN tambahkan READ_MEDIA_IMAGES).
3. Buat di lib/core/:
   - config/env_config.dart (baca SUPABASE_URL & SUPABASE_ANON_KEY lewat String.fromEnvironment, jangan hardcode) dan config/supabase_config.dart.
   - constants/app_constants.dart (enum/konstanta category, license_type: personal/commercial/exclusive, order status, artwork status, bucket 'rupaka-media').
   - theme/app_colors.dart, theme/app_theme.dart (Light Mode Botanical Cream #FFF6C0 + #2F6B3F / #7FB77E & Dark Mode Deep Forest Night #111813 + #7FB77E / #2F6B3F, font Space Grotesk, Archivo, JetBrains Mono), dan theme/theme_provider.dart (persist ke shared_preferences key 'rupaka_theme_mode_v1').
   - services/location_service.dart (geolocator + rumus Haversine), services/media_picker_service.dart (image_picker <= 5MB & file_picker PNG/JPG/PDF/ZIP <= 25MB), services/local_notification_service.dart (flutter_local_notifications).
   - utils/formatters.dart (Rupiah Rp & tanggal Indonesia).
4. Buat 5 model Dart di lib/models/ sesuai skema di docs/SDD.md: profile_model.dart, artwork_model.dart, artwork_asset_model.dart, order_model.dart, review_model.dart (lengkap fromJson, toJson, copyWith).
5. Buat file SQL di supabase/migrations/001_initial_schema.sql dan supabase/policies/002_rls_and_rpc.sql persis sesuai docs/SDD.md (5 tabel, indeks, RLS ketat, 3 RPC atomik: claim_free_artwork, approve_rupaka_order, reject_rupaka_order, serta trigger on_auth_user_created).

Setelah selesai, jalankan `flutter pub get` dan `flutter analyze` hingga 0 error/warning, lalu buatkan ringkasan untuk saya catat di docs/ai-log/anggota-1.md.
```

---

## Prompt T02 — Welcome Screen, Login & Register (Email + OAuth Google & Facebook)
**Jalankan dulu di terminal:** `git checkout main && git pull origin main && git checkout -b feat/T02-welcome-auth-oauth`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-02), docs/SDD.md, dan docs/UI_UX_FLOW.md.
Saya Anggota 1 (Rendi Wija Kusuma). Kerjakan task T02 (FR-02) di lib/features/auth_profile/ dengan pola wajib Screen -> Provider -> Repository (dilarang memanggil Supabase langsung dari Screen).

Yang wajib dibuat di T02:
1. data/auth_repository.dart:
   - signInWithEmail(email, password), signUpWithEmail(email, password, fullName, username), signInWithOAuth(OAuthProvider provider) dengan redirectTo 'io.rupaka.app://login-callback/' (mendukung Google & Facebook saja, TANPA Apple), signOut(), serta authStateChanges.
2. presentation/providers/auth_provider.dart (ChangeNotifier) dengan state isLoading, errorMessage (Bahasa Indonesia ramah), dan currentUser.
3. presentation/screens/welcome_screen.dart:
   - Splash singkat 0,9 detik -> 1 layar penuh: 58% atas berupa 2 baris Living Gallery Marquee bergerak pelan berlawanan arah dengan gradasi pudar atas/bawah; 42% bawah menampilkan logo Rupaka, slogan "Karya nyata. Lisensi jelas.", 1 kalimat penjelas singkat, tombol "Mulai Sekarang" & "Sudah punya akun? Masuk".
   - Simpan flag 'rupaka_welcome_seen_v1' di shared_preferences dan hormati MediaQuery.disableAnimationsOf(context).
4. presentation/screens/login_screen.dart & register_screen.dart:
   - Form dengan GlobalKey<FormState>, validasi inline, toggle visibilitas password, tombol utama, divider "atau lanjutkan dengan", dan 2 tombol logo bulat sejajar (52x52dp, jarak 14dp) untuk Google & Facebook (TANPA Apple).
   - Mendukung Light Mode & Dark Mode lewat Theme.of(context) tanpa warna hex hardcode.

Jalankan `flutter analyze` hingga bersih dan buatkan ringkasan untuk docs/ai-log/anggota-1.md.
```

---

## Prompt T03 — Navigasi Utama (4 Tab) & Shared UI & Motion Kit
**Jalankan dulu di terminal:** `git checkout main && git pull origin main && git checkout -b feat/T03-navigation-shared-motion-kit`

```text
Baca AGENTS.md, docs/SRS.md (FR-03), docs/SDD.md (Bagian 6.1), dan docs/UI_UX_FLOW.md (Bagian 3 & 5).
Saya Anggota 1 (Rendi Wija Kusuma). Kerjakan task T03 (FR-03) di lib/core/router/, lib/core/widgets/, dan lib/main.dart.

Yang wajib dibuat di T03:
1. Shared UI & Motion Kit di lib/core/widgets/ (agar Anggota 2-5 tinggal memanggil):
   - rupaka_shimmer.dart: RupakaShimmer, ExploreGridSkeleton, DetailSkeleton, OrderListSkeleton (1250ms linear gradient sweep, sesuai Light/Dark Mode).
   - rupaka_button.dart: RupakaButton (minHeight: 48, built-in inline loading spinner, efek tekan scale 0.97, HapticFeedback.lightImpact()).
   - rupaka_overlays.dart: showRupakaSheet (Modal Bottom Sheet radius atas 20dp + drag handle), showRupakaDialog (Confirmation Dialog pop halus), showRupakaSnackBar (Floating Toast dengan warna semantik success/warning/danger), dan showRupakaImageLightbox (Full-screen InteractiveViewer pinch-to-zoom).
   - watermark_overlay.dart (CustomPainter diagonal "RUPAKA • PREVIEW" elegan), license_badge.dart, offline_banner.dart (collapsible AnimatedSize + AnimatedOpacity), dan rupaka_state_views.dart (RupakaEmptyState & RupakaErrorView dengan tombol Coba Lagi).
2. lib/core/router/app_router.dart & main_shell_screen.dart:
   - Bottom Navigation 4 tab: Explore, Publish, Aktivitas, Profil (gunakan placeholder screen ringan jika layar anggota lain belum di-merge, agar app tetap compile 100%).
   - Cek sesi & flag 'rupaka_welcome_seen_v1': belum lihat Welcome -> WelcomeScreen; belum login -> LoginScreen; sudah login -> MainShellScreen.
3. Hubungkan MultiProvider (ThemeProvider, AuthProvider, dll.) di lib/main.dart dengan MaterialApp(theme: AppTheme.light(), darkTheme: AppTheme.dark(), themeMode: themeProvider.themeMode).

Jalankan `flutter analyze` hingga 0 error/warning dan buatkan ringkasan untuk docs/ai-log/anggota-1.md.
```

---

## Prompt T04 — Profil Pengguna, Unggah QRIS & Toggle Light/Dark Mode
**Pastikan di branch kamu:** `git checkout anggota-1-rendi && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-04), docs/SDD.md, dan docs/UI_UX_FLOW.md.
Saya Anggota 1 (Rendi Wija Kusuma). Kerjakan task T04 (FR-04) di lib/features/auth_profile/ dengan pola Screen -> Provider -> Repository.

Yang wajib dibuat di T04:
1. data/profile_repository.dart: fetchProfile(userId), updateProfile(...), uploadAvatar(userId, file) ke 'rupaka-media/avatars/{uid}/', uploadQris(userId, file) ke 'rupaka-media/qris/{uid}/', dan generate Signed URL untuk avatar & QRIS.
2. presentation/providers/profile_provider.dart (ChangeNotifier).
3. presentation/screens/profile_screen.dart:
   - Tampilkan avatar, nama, @username, kota, form edit profil (nama, username, bio, kota) + unggah foto profil via MediaPickerService.
   - Switch Toggle Light Mode / Dark Mode yang memanggil ThemeProvider.toggleTheme() secara instan.
   - Kartu status QRIS ("Terpasang" / "Belum Diatur") -> navigasi ke QrisSetupScreen, pintasan ke AboutScreen, dan tombol Keluar (pakai showRupakaDialog konfirmasi).
4. presentation/screens/qris_setup_screen.dart:
   - Tampilkan pratinjau gambar QRIS di dalam bingkai warna putih murni (#FFFFFF) dengan padding 12dp baik di Light maupun Dark Mode agar kode QR selalu terbaca scanner.
   - Pilih gambar QRIS via MediaPickerService (<= 5MB), simpan dengan RupakaButton + feedback showRupakaSnackBar.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-1.md.
```

---

## Prompt T05 — Halaman About Tim & Verifikasi Build Release APK
**Pastikan di branch kamu:** `git checkout anggota-1-rendi && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-05), dan docs/UI_UX_FLOW.md.
Saya Anggota 1 (Rendi Wija Kusuma). Kerjakan task T05 (FR-05) di lib/features/auth_profile/presentation/screens/about_screen.dart.

Yang wajib dibuat di T05:
1. Buat AboutScreen yang bersih (tanpa nested cards, border 1px, dukung Light & Dark Mode) menampilkan:
   - Deskripsi singkat Rupaka, versi aplikasi (1.0.0), dan institusi: "UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)".
   - Daftar lengkap 5 anggota tim beserta NIM dan peran persis sesuai AGENTS.md:
     1. Rendi Wija Kusuma (2415051045) — Ketua: Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About & Rilis APK
     2. I Kadek Brilianta Prawira Arta (2415052013) — Explore, Pencarian, Filter, GPS Terdekat & Cache Offline
     3. Ni Komang Tri Lindyasari (2415051017) — Form Publish, Upload Gambar/File Asli, GPS, Draf Lokal & Karyaku
     4. Gena Anggarani (2415051038) — Detail Karya Watermark, Lisensi, Klaim Gratis + Traktir QRIS, Checkout & Notifikasi
     5. I Ketut Alit Junaedi Wardana (2415051050) — Pesanan Masuk (RPC + Auto Sold Out), Koleksi RLS, Sertifikat Offline & Verified Review
2. Verifikasi `flutter analyze`, `flutter test`, dan arahkan perintah build rilis `flutter build apk --release --dart-define-from-file=env.json`.
3. Buatkan ringkasan untuk docs/ai-log/anggota-1.md.
```

---

## Prompt Cek Akhir Sebelum Pull Request (Pakai di Akhir Setiap Task)
```text
Audit kode yang baru saya buat terhadap AGENTS.md dan checklist anti-slop di docs/UI_UX_FLOW.md:
1. Pastikan tidak ada pemanggilan Supabase langsung dari Screen/Widget.
2. Pastikan tidak ada warna hex hardcode (semua lewat Theme.of(context) / AppColors) dan sudah aman untuk Light & Dark Mode.
3. Pastikan tidak ada nested cards, emoji sebagai ikon, atau spinner polos.
4. Jalankan `flutter analyze` dan pastikan 0 error/warning, lalu susun entri log untuk docs/ai-log/anggota-1.md.
```
