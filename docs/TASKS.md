# TASKS.md — Daftar 25 Task Kolaborasi Tim Rupaka (`T01`–`T25`)

Pembagian kerja 5 anggota dalam satu repositori GitHub (`https://github.com/rendiwkus/rupaka`) untuk meminimalkan konflik merge.

## Aturan Branching
- Buat branch dari `main` dengan format: `feat/T<nomor>-<deskripsi-singkat>` (contoh: `feat/T07-explore-grid`).
- Kerjakan hanya di folder kepemilikan masing-masing.
- Pastikan `flutter analyze` bersih sebelum membuka Pull Request ke `main`.
- Catat setiap sesi AI di `docs/ai-log/anggota-<n>.md`.

---

## Anggota 1 (Ketua) — Fondasi, Auth, Navigasi, Profil QRIS, About & Rilis APK
**Folder:** `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`

- [ ] **T01** — Setup fondasi proyek (`pubspec.yaml`, `EnvConfig`, `SupabaseConfig`, `AppColors`, `AppTheme`), 5 model data di `lib/models/`, serta script SQL 5 tabel + RLS + bucket `rupaka-media` di `supabase/`.
- [ ] **T02** — Implementasi `AuthRepository`, `AuthProvider`, `LoginScreen`, dan `RegisterScreen` (termasuk pembuatan otomatis baris `profiles`).
- [ ] **T03** — Implementasi `AppRouter` dan `MainShellScreen` (Bottom Navigation 4 tab: Explore, Publish, Aktivitas, Profil) serta shared widgets di `lib/core/widgets/` (`WatermarkOverlay`, `LicenseBadge`, `EmptyState`).
- [ ] **T04** — Implementasi `ProfileRepository`, `ProfileProvider`, `ProfileScreen` (edit nama, username, bio, kota, avatar), dan `QrisSetupScreen` (unggah gambar QRIS kreator via Kamera/Galeri).
- [ ] **T05** — Implementasi `AboutScreen` (informasi aplikasi & profil 5 anggota tim) serta build verifikasi `app-release.apk`.

---

## Anggota 2 — Galeri Explore, Pencarian, Filter, GPS Terdekat & Cache Offline
**Folder:** `lib/features/explore/`

- [ ] **T06** — Implementasi `ExploreRepository` dan `ExploreProvider` untuk memuat katalog `artworks` (`active` & `sold_out`) beserta informasi kreator (`profiles`).
- [ ] **T07** — Implementasi `ExploreScreen` dan `ArtworkCard` (grid 2 kolom, badge lisensi, harga, status `Sold Out`, dan *pull-to-refresh*).
- [ ] **T08** — Implementasi pencarian teks (judul/deskripsi) serta filter kategori (`ilustrasi`, `template`, `fotografi`, `preset`, `ebook`) dan filter jenis lisensi/harga (`FilterBar`).
- [ ] **T09** — Integrasi GPS (`LocationService`) pada *Explore* untuk fitur filter & pengurutan **"Kreator Terdekat"** dengan perhitungan jarak (km).
- [ ] **T10** — Implementasi `ExploreCacheService` (`shared_preferences`) agar data galeri terakhir tetap tampil saat offline lengkap dengan banner mode offline.

---

## Anggota 3 — Form Publish, Upload Gambar/GPS, Draf Lokal & Karyaku
**Folder:** `lib/features/publish/`

- [ ] **T11** — Implementasi `PublishRepository` dan `PublishProvider` untuk unggah pratinjau (`previews/`) & file asli (`assets/`) ke `rupaka-media`, lalu insert ke `artworks` dan `artwork_assets`.
- [ ] **T12** — Implementasi `PublishScreen` dan `LicenseSelector`: pilih gambar pratinjau & file asli via Kamera/Galeri, pilih 3 lisensi (`personal` otomatis Rp 0, `commercial`/`exclusive` wajib harga > 0), dan validasi form.
- [ ] **T13** — Integrasi GPS (`LocationService`) pada `PublishScreen` untuk menandai kota dan koordinat kreator saat unggah karya.
- [ ] **T14** — Implementasi `DraftStorageService` (`shared_preferences`) untuk auto-save draf form publish, pemulihan draf (`DraftBanner`), dan pembersihan draf setelah berhasil publish.
- [ ] **T15** — Implementasi `MyArtworksProvider` dan `MyArtworksScreen` (**Karyaku**) untuk melihat daftar karya milik kreator login, edit metadata, atau ubah status ke `archived`.

---

## Anggota 4 — Detail Karya Watermark, Lisensi, Klaim Gratis, Checkout QRIS & Notifikasi
**Folder:** `lib/features/detail_checkout/`

- [ ] **T16** — Implementasi `DetailCheckoutRepository`, `ArtworkDetailProvider`, dan `ArtworkDetailScreen` dengan `WatermarkOverlay` diagonal untuk karya berbayar yang belum dimiliki pembeli.
- [ ] **T17** — Implementasi `LicenseSummaryCard` yang menampilkan ringkasan hak guna eksplisit untuk `Personal`, `Komersial`, dan `Eksklusif` (1x jual).
- [ ] **T18** — Implementasi alur **Klaim Gratis** (`personal`, Rp 0): buat order langsung `approved` dengan `RPK-YYYY-XXXXXX`, tampilkan modal sukses dengan tombol sukarela **"Traktir Kreator (QRIS)"** (`TraktirQrisSheet`) dan rekomendasi karya berbayar kreator tersebut.
- [ ] **T19** — Implementasi `CheckoutProvider` dan `CheckoutQrisScreen`: tampilkan QRIS kreator, nominal, unggah bukti transfer via Kamera/Galeri ke `payment-proofs/`, buat order `pending`, serta proteksi status `sold_out`.
- [ ] **T20** — Integrasi `LocalNotificationService` (`flutter_local_notifications`) untuk notifikasi lokal saat klaim gratis berhasil dan saat bukti transfer QRIS berhasil dikirim.

---

## Anggota 5 — Pesanan Masuk, Koleksi Saya (RLS), Sertifikat Offline & Verified Review
**Folder:** `lib/features/orders_collection/`

- [ ] **T21** — Implementasi `OrdersRepository`, `IncomingOrdersProvider`, dan `IncomingOrdersScreen` (**Pesanan Masuk**) bagi kreator untuk melihat daftar pesanan dan pratinjau bukti transfer.
- [ ] **T22** — Implementasi logika verifikasi pesanan: aksi **Setujui** (generate `RPK-YYYY-XXXXXX`, set `approved`, dan otomatis set `artworks.status = 'sold_out'` khusus `exclusive`) serta aksi **Tolak** dengan validasi `rejection_reason` wajib.
- [ ] **T23** — Implementasi `CollectionRepository`, `CollectionProvider`, dan `CollectionScreen` (**Koleksi Saya**) untuk menampilkan karya `approved` milik pembeli dan membuka file asli dari `artwork_assets` (terproteksi RLS).
- [ ] **T24** — Implementasi `LicenseCertificateScreen` dan `CertificateCard` yang menyimpan data koleksi & sertifikat lisensi (`RPK-YYYY-XXXXXX`) ke `shared_preferences` agar dapat dibuka saat offline.
- [ ] **T25** — Implementasi `ReviewRepository`, `ReviewProvider`, dan `VerifiedReviewSection` agar hanya pembeli berstatus `approved` yang dapat mengirim rating (1–5) dan ulasan (1 ulasan per order).
