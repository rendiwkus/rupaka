# TASKS.md — Task Breakdown & Panduan Vibe Coding Tim Rupaka (`T01`–`T25`)

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Target Pengumpulan:** **19 Desember 2026** (E-Learning Undiksha)
- **Repositori:** `https://github.com/rendiwkus/rupaka`

---

## 1. Peta Dependensi & Alur Kerja Paralel (Antar 5 Anggota)

> **Kunci Kecepatan:** Begitu **Anggota 1 menyelesaikan `T01` + `T03`** (fondasi model, tema Light/Dark, service bersama, dan migrasi Supabase) pada Hari 1, **Anggota 2, 3, 4, dan 5 langsung dapat bekerja 100% paralel** di folder fitur masing-masing tanpa saling menunggu dan tanpa konflik Git!

```mermaid
flowchart LR
    T01["T01: Fondasi, Theme Light/Dark, 5 Model, SQL/RLS/RPC (Rendi)"]
    T02["T02: Auth Login/Register (Rendi)"]
    T03["T03: MainShell 4 Tab & Shared Widgets (Rendi)"]
    T04["T04: Profil, QRIS & Toggle Tema (Rendi)"]
    T05["T05: About Tim & Release APK (Rendi)"]

    M2["T06–T10: Modul Explore + GPS + Offline (Brilianta)"]
    M3["T11–T15: Modul Publish + FilePicker + Draf + Karyaku (Tri Lindyasari)"]
    M4["T16–T20: Modul Detail Watermark + Klaim + Checkout + Notif (Gena)"]
    M5["T21–T25: Modul Pesanan RPC + Koleksi RLS + Sertifikat + Review (Alit)"]

    T01 --> T02 --> T03 --> T04
    T01 --> M2
    T01 --> M3
    T01 --> M4
    T01 --> M5
    T03 --> M2
    T03 --> M3
    T03 --> M4
    T03 --> M5
    T04 --> T05
    M2 --> T05
    M3 --> T05
    M4 --> T05
    M5 --> T05
```

---

## 2. Jadwal Sprint 4 Hari (16 – 19 Desember 2026)

| Hari | Tanggal | Fokus Utama | Target Selesai |
|---|---|---|---|
| **Hari 1** | 16 Des 2026 | Fondasi + Setup Supabase + Mulai Modul Paralel | Rendi: `T01`, `T02`, `T03` merge ke `main`. Brilianta/Tri/Gena/Alit: setup `env.json` lokal & mulai `T06`, `T11`, `T16`, `T21`. |
| **Hari 2** | 17 Des 2026 | Implementasi Inti Seluruh 5 Modul | Rendi: `T04`. Brilianta: `T06`–`T08`. Tri: `T11`–`T13`. Gena: `T16`–`T18`. Alit: `T21`–`T23`. |
| **Hari 3** | 18 Des 2026 | Fitur Perangkat (GPS, Offline, Notifikasi), Verified Review & Integrasi PR | Rendi: `T05` (About). Brilianta: `T09`–`T10`. Tri: `T14`–`T15`. Gena: `T19`–`T20`. Alit: `T24`–`T25`. Integrasi penuh & uji end-to-end di Light + Dark Mode. |
| **Hari 4** | 19 Des 2026 | Bugfix, Build `app-release.apk`, Rekam Demo 5–6 Menit & Pengumpulan | Rendi build & rilis `app-release.apk`, finalisasi `docs/ai-log/`, PDF Worksheet, upload ke E-Learning Undiksha. |

---

## 3. Rincian 25 Task (`T01` – `T25`)

### Anggota 1 (Ketua) — **Rendi Wija Kusuma** (`2415051045`)
**Folder Kepemilikan:** `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml`

- [ ] **T01** *(FR-01)* — Setup `pubspec.yaml` (paket resmi di `docs/PRD.md`), konfigurasi izin Android 13+/14+ & Deep Link OAuth (`io.rupaka.app://login-callback/`) di `AndroidManifest.xml`, `EnvConfig`, `SupabaseConfig`, `AppColors` + `AppTheme` (**Light & Dark Mode**), `ThemeProvider`, 5 model di `lib/models/`, 3 core services (`LocationService`, `MediaPickerService`, `LocalNotificationService`), serta migrasi SQL + RLS + 3 RPC atomik + trigger `on_auth_user_created` di `supabase/`.
  - **Branch:** `feat/T01-foundation-supabase-theme`
- [ ] **T02** *(FR-02)* — Implementasi `WelcomeScreen` (Splash singkat + *Living Gallery Marquee* 2 baris + slogan *"Karya nyata. Lisensi jelas."* + flag `rupaka_welcome_seen_v1`), `AuthRepository` (Email + `signInWithOAuth` Google & Facebook, tanpa Apple), `AuthProvider`, `LoginScreen`, dan `RegisterScreen` (2 tombol logo bulat Google & Facebook `52×52dp`).
  - **Branch:** `feat/T02-welcome-auth-oauth`
- [ ] **T03** *(FR-03)* — Implementasi `AppRouter`, `MainShellScreen` (Bottom Navigation 4 tab: Explore, Publish, Aktivitas, Profil), dan **Shared UI & Motion Kit** di `lib/core/widgets/` (`RupakaShimmer`, `RupakaButton`, `showRupakaSheet`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox`, `WatermarkOverlay`, `LicenseBadge`, `RupakaEmptyState`, `RupakaErrorView`, `OfflineBanner`).
  - **Branch:** `feat/T03-navigation-shared-motion-kit`
- [ ] **T04** *(FR-04)* — Implementasi `ProfileRepository`, `ProfileProvider`, `ProfileScreen` (edit profil + **toggle Light/Dark Mode**), dan `QrisSetupScreen` (unggah QRIS ke `rupaka-media/qris/{uid}/` + bingkai putih `#FFFFFF`).
  - **Branch:** `feat/T04-profile-qris-theme-toggle`
- [ ] **T05** *(FR-05)* — Implementasi `AboutScreen` (tampilkan 5 anggota tim + NIM + peran + versi) dan verifikasi build `app-release.apk` via `flutter build apk --release --dart-define-from-file=env.json`.
  - **Branch:** `feat/T05-about-release-apk`

---

### Anggota 2 — **I Kadek Brilianta Prawira Arta** (`2415052013`)
**Folder Kepemilikan:** `lib/features/explore/`

- [ ] **T06** *(FR-06)* — Implementasi `ExploreRepository` (query `artworks` `active`/`sold_out` + join `profiles` + Signed URL pratinjau) dan `ExploreProvider`.
  - **Branch:** `feat/T06-explore-repository-provider`
- [ ] **T07** *(FR-07)* — Implementasi `ExploreScreen` dan `ArtworkCard` (grid 2 kolom, `cached_network_image`, `LicenseBadge`, harga `monoCode`, overlay `Sold Out`, *pull-to-refresh*).
  - **Branch:** `feat/T07-explore-grid-ui`
- [ ] **T08** *(FR-08)* — Implementasi pencarian judul/deskripsi (debounce 350ms), filter 5 kategori, dan filter 3 jenis lisensi/harga (`FilterBar`).
  - **Branch:** `feat/T08-explore-search-filter`
- [ ] **T09** *(FR-09)* — Integrasi `LocationService` (`geolocator`) untuk toggle **"Kreator Terdekat"** (perhitungan jarak Haversine km + urutkan terdekat + graceful fallback jika izin ditolak).
  - **Branch:** `feat/T09-explore-nearby-gps`
- [ ] **T10** *(FR-10)* — Implementasi `ExploreCacheService` (`shared_preferences`, key `rupaka_explore_cache_v1`, maks 50 item) + tampilkan `OfflineBanner` saat perangkat offline.
  - **Branch:** `feat/T10-explore-offline-cache`

---

### Anggota 3 — **Ni Komang Tri Lindyasari** (`2415051017`)
**Folder Kepemilikan:** `lib/features/publish/`

- [ ] **T11** *(FR-11)* — Implementasi `PublishRepository` dan `PublishProvider`: validasi ukuran (pratinjau ≤ 5 MB, file asli ≤ 25 MB), upload ke `previews/` & `assets/`, insert ke `artworks` + `artwork_assets` (dengan rollback jika gagal).
  - **Branch:** `feat/T11-publish-repository-upload`
- [ ] **T12** *(FR-12)* — Implementasi `PublishScreen` dan `LicenseSelector`: picker pratinjau (`image_picker`), picker file asli `PNG/JPG/PDF/ZIP` (`file_picker`), validasi `Form` + `GlobalKey`, harga otomatis Rp 0 saat `personal` dan wajib ≥ Rp 1.000 saat `commercial`/`exclusive`, peringatan jika QRIS belum terpasang.
  - **Branch:** `feat/T12-publish-form-license`
- [ ] **T13** *(FR-13)* — Integrasi `LocationService` pada `PublishScreen` untuk tombol *"Deteksi Lokasi"* (mengisi `city`, `latitude`, `longitude`).
  - **Branch:** `feat/T13-publish-gps-location`
- [ ] **T14** *(FR-14)* — Implementasi `DraftStorageService` (`shared_preferences`, key `rupaka_publish_draft_v1`) dengan auto-save 500ms, `DraftBanner` (*Pulihkan* / *Hapus*), dan hapus otomatis setelah publish sukses.
  - **Branch:** `feat/T14-publish-local-draft`
- [ ] **T15** *(FR-15)* — Implementasi `MyArtworksProvider` dan `MyArtworksScreen` (**Karyaku**): tampilkan semua karya kreator (`active`/`sold_out`/`archived`), edit metadata, dan arsipkan/aktifkan kembali (non-`sold_out`).
  - **Branch:** `feat/T15-my-artworks-management`

---

### Anggota 4 — **Gena Anggarani** (`2415051038`)
**Folder Kepemilikan:** `lib/features/detail_checkout/`

- [ ] **T16** *(FR-16)* — Implementasi `DetailCheckoutRepository`, `ArtworkDetailProvider`, dan `ArtworkDetailScreen` dengan `WatermarkOverlay` diagonal (`RUPAKA • PREVIEW`) untuk karya berbayar yang belum dimiliki pembeli.
  - **Branch:** `feat/T16-artwork-detail-watermark`
- [ ] **T17** *(FR-17)* — Implementasi `LicenseSummaryCard` yang menjelaskan hak guna eksplisit `Personal`, `Komersial`, dan `Eksklusif (1x Jual)` beserta tampilan daftar ulasan terverifikasi di halaman detail.
  - **Branch:** `feat/T17-license-summary-card`
- [ ] **T18** *(FR-18)* — Implementasi alur **Klaim Gratis** (`personal` via RPC `claim_free_artwork`): modal sukses menampilkan Kode Lisensi `RPK-YYYY-XXXXXX`, tombol sukarela *"Traktir Kreator (QRIS)"* (`TraktirQrisSheet`), dan rekomendasi hingga 4 karya berbayar kreator tersebut.
  - **Branch:** `feat/T18-free-claim-traktir-qris`
- [ ] **T19** *(FR-19)* — Implementasi `CheckoutProvider` dan `CheckoutQrisScreen`: tampilkan QRIS kreator (bingkai putih `#FFFFFF`), nominal, unggah bukti transfer ke `payment-proofs/`, insert order `pending`, serta proteksi `sold_out` & QRIS kosong.
  - **Branch:** `feat/T19-checkout-qris-proof`
- [ ] **T20** *(FR-20)* — Integrasi `LocalNotificationService` untuk notifikasi lokal saat klaim gratis berhasil dan saat bukti transfer QRIS terkirim (termasuk request `POST_NOTIFICATIONS` Android 13+).
  - **Branch:** `feat/T20-local-notifications`

---

### Anggota 5 — **I Ketut Alit Junaedi Wardana** (`2415051050`)
**Folder Kepemilikan:** `lib/features/orders_collection/`

- [ ] **T21** *(FR-21)* — Implementasi `OrdersRepository`, `IncomingOrdersProvider`, dan `IncomingOrdersScreen` (**Pesanan Masuk**) dengan filter status dan pratinjau zoomable bukti transfer (Signed URL).
  - **Branch:** `feat/T21-incoming-orders-list`
- [ ] **T22** *(FR-22)* — Implementasi verifikasi pesanan oleh kreator: tombol *Setujui* memanggil RPC `approve_rupaka_order` (terbit `RPK-YYYY-XXXXXX` + otomatis `sold_out` untuk `exclusive`) dan tombol *Tolak* dengan dialog alasan wajib ≥ 5 karakter via RPC `reject_rupaka_order`.
  - **Branch:** `feat/T22-order-verification-rpc`
- [ ] **T23** *(FR-23)* — Implementasi `CollectionRepository`, `CollectionProvider`, dan `CollectionScreen` (**Koleksi Saya**) untuk karya `approved` pembeli + akses unduh file asli (`artwork_assets` via RLS + Signed URL 60 detik + `url_launcher`).
  - **Branch:** `feat/T23-my-collection-rls-download`
- [ ] **T24** *(FR-24)* — Implementasi `LicenseCertificateScreen` dan `CertificateCard` yang menyimpan koleksi & sertifikat (`RPK-YYYY-XXXXXX`) ke `shared_preferences` (`rupaka_offline_certs_v1`) agar tetap terbuka saat offline + tombol salin kode.
  - **Branch:** `feat/T24-offline-license-certificate`
- [ ] **T25** *(FR-25)* — Implementasi `ReviewRepository`, `ReviewProvider`, dan `VerifiedReviewSection`: hanya pembeli `approved` yang belum mengulas `order_id` terkait yang dapat mengirim rating 1–5 dan komentar (ditegakkan di UI + RLS).
  - **Branch:** `feat/T25-verified-review`

---

## 4. Template Prompt Vibe Coding Siap Pakai (Copy-Paste ke AI Agent)

Setiap anggota cukup mengganti `[TXX]` lalu menyalin prompt sesuai perannya ke AI coding agent (Antigravity / VS Code):

### Prompt Anggota 1 (Rendi Wija Kusuma — `T01`–`T05`)
> Baca `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, dan `docs/TASKS.md`. Saya Anggota 1 (Rendi Wija Kusuma). Kerjakan task `[TXX]` hanya di folder kepemilikan saya (`lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml`). Ikuti pola `Screen → Provider → Repository`, token warna Light & Dark Mode, Welcome Marquee, Login Email + 2 tombol logo bulat Google & Facebook (tanpa Apple), trigger `on_auth_user_created`, dan Shared UI & Motion Kit. Setelah selesai, jalankan `flutter analyze` dan ringkas hasil untuk `docs/ai-log/anggota-1.md`.

### Prompt Anggota 2 (I Kadek Brilianta Prawira Arta — `T06`–`T10`)
> Baca `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, dan `docs/TASKS.md`. Saya Anggota 2 (I Kadek Brilianta Prawira Arta). Kerjakan task `[TXX]` hanya di `lib/features/explore/`. Gunakan model dari `lib/models/`, service dari `lib/core/services/`, dan token tema Light/Dark lewat `Theme.of(context)` tanpa warna hex hardcode. Pastikan 4 state UI (`Loading`, `Empty`, `Error`, `OfflineBanner`) berfungsi. Jalankan `flutter analyze` dan siapkan catatan untuk `docs/ai-log/anggota-2.md`.

### Prompt Anggota 3 (Ni Komang Tri Lindyasari — `T11`–`T15`)
> Baca `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, dan `docs/TASKS.md`. Saya Anggota 3 (Ni Komang Tri Lindyasari). Kerjakan task `[TXX]` hanya di `lib/features/publish/`. Pastikan pratinjau memakai `image_picker` (≤ 5 MB), file asli memakai `file_picker` (`PNG/JPG/PDF/ZIP`, ≤ 25 MB), harga otomatis `0` saat `personal`, draf memakai key `rupaka_publish_draft_v1`, dan UI mendukung Light/Dark Mode. Jalankan `flutter analyze` dan siapkan catatan untuk `docs/ai-log/anggota-3.md`.

### Prompt Anggota 4 (Gena Anggarani — `T16`–`T20`)
> Baca `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, dan `docs/TASKS.md`. Saya Anggota 4 (Gena Anggarani). Kerjakan task `[TXX]` hanya di `lib/features/detail_checkout/`. Pastikan karya berbayar belum dimiliki memakai `WatermarkOverlay` diagonal, klaim gratis memanggil RPC `claim_free_artwork` (bukan insert langsung `approved`), area gambar QRIS berbingkai putih `#FFFFFF` di Light/Dark Mode, dan notifikasi lokal memakai `LocalNotificationService`. Jalankan `flutter analyze` dan siapkan catatan untuk `docs/ai-log/anggota-4.md`.

### Prompt Anggota 5 (I Ketut Alit Junaedi Wardana — `T21`–`T25`)
> Baca `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, dan `docs/TASKS.md`. Saya Anggota 5 (I Ketut Alit Junaedi Wardana). Kerjakan task `[TXX]` hanya di `lib/features/orders_collection/`. Pastikan verifikasi pesanan memanggil RPC `approve_rupaka_order` dan `reject_rupaka_order`, unduh file asli memakai RLS `artwork_assets` + Signed URL 60 detik, sertifikat offline disimpan di `rupaka_offline_certs_v1`, dan *Verified Review* hanya aktif untuk order `approved` yang belum diulas. Jalankan `flutter analyze` dan siapkan catatan untuk `docs/ai-log/anggota-5.md`.

---

## 5. Checklist Integrasi Akhir Sebelum Pengumpulan (19 Desember 2026)

- [ ] Seluruh 25 task (`T01`–`T25`) ter-merge ke `main` via Pull Request dengan status CI hijau.
- [ ] Uji skenario end-to-end dengan 2 akun (Akun Kreator & Akun Pembeli) pada Light Mode dan Dark Mode:
  1. Register/Login + Setup QRIS + Toggle Dark Mode.
  2. Publish karya `personal` (file PDF/PNG) + uji Draf Lokal + GPS.
  3. Publish karya `exclusive` (file ZIP/JPG) + cek Watermark di Detail.
  4. Explore: Search, Filter kategori/lisensi, Kreator Terdekat (GPS), dan **uji Mode Pesawat (Offline Cache)**.
  5. Klaim gratis (`RPK-YYYY-XXXXXX` + Notifikasi Lokal + Traktir QRIS + Rekomendasi berbayar).
  6. Checkout QRIS karya `exclusive` + unggah bukti transfer + Notifikasi Lokal.
  7. Verifikasi Pesanan Masuk (uji Tolak dengan alasan wajib, lalu uji Setujui → otomatis `sold_out`).
  8. Koleksi Saya: unduh file asli (Signed URL RLS), buka **Sertifikat Lisensi saat Mode Pesawat (Offline)**, dan tulis **Verified Review**.
- [ ] Build `app-release.apk` dan cek pemasangan di perangkat Android fisik.
- [ ] Rekam video demo 5–6 menit dan lengkapi PDF Worksheet + seluruh `docs/ai-log/anggota-1..5.md`.
