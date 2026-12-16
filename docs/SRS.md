# Software Requirements Specification (SRS) — Rupaka

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Versi:** 1.0
- **Tanggal:** 16 Desember 2026
- **Dokumen Terkait:** `docs/PRD.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`

---

## 1. Pendahuluan

### 1.1. Tujuan Dokumen
Dokumen SRS ini menjabarkan spesifikasi kebutuhan fungsional (`FR-01`–`FR-25`), kebutuhan non-fungsional (`NFR-01`–`NFR-08`), kebutuhan antarmuka eksternal, matriks izin perangkat Android 13+/14+, serta penanganan kondisi tepi (*edge cases*) untuk aplikasi mobile **Rupaka** agar seluruh 5 anggota tim dan AI coding agent memiliki acuan implementasi yang terukur dan dapat diuji.

### 1.2. Kelas Pengguna (Dual-Role Single Account)
Rupaka menggunakan satu tipe akun (`auth.users` ↔ `profiles`) dengan dua peran kontekstual yang aktif bersamaan:
1. **Pengguna sebagai Kreator:** Melengkapi QRIS di profil, mengunggah karya (pratinjau + file asli `PNG/JPG/PDF/ZIP`), menyimpan draf lokal, mengelola daftar *Karyaku*, dan memverifikasi *Pesanan Masuk* (`approved` / `rejected`).
2. **Pengguna sebagai Pembeli / Penikmat:** Menjelajahi *Explore* (online/offline), menyaring *Kreator Terdekat* via GPS, mengklaim karya gratis (`personal`), membeli karya berbayar (`commercial`/`exclusive`) via QRIS + bukti transfer, mengakses *Koleksi Saya* & *Sertifikat Lisensi Offline*, serta menulis *Verified Review*.

### 1.3. Batasan Lingkungan Operasi
- **Target OS Utama:** Android minimal API 24 (Android 7.0), target API 34/35 (Android 14/15).
- **Framework:** Flutter stable (Dart `^3.14.0`).
- **Backend:** Supabase Cloud (PostgreSQL 15+, GoTrue Auth, PostgREST, Supabase Storage bucket `rupaka-media`).
- **Konektivitas:** Membutuhkan internet untuk transaksi & sinkronisasi Supabase; mendukung mode **Offline Read** untuk galeri terakhir (*Explore*), *Draf Form Publish*, dan *Koleksi/Sertifikat Lisensi Offline*.

---

## 2. Kebutuhan Fungsional (`FR-01` – `FR-25`)

Setiap kebutuhan fungsional dipetakan **1-ke-1** dengan Task `T01`–`T25` di `docs/TASKS.md`.

### 2.1. Modul 1 — Fondasi, Auth, Navigasi, Profil QRIS, Tema & About (`Anggota 1 — Rendi Wija Kusuma`)

| ID | Kebutuhan Fungsional | Input | Proses & Aturan Validasi | Output yang Diharapkan |
|---|---|---|---|---|
| **FR-01** | Konfigurasi Proyek, Tema Light/Dark & Backend Supabase | `env.json` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) | Aplikasi membaca env via `String.fromEnvironment`, menginisialisasi `Supabase.initialize`, menyediakan `AppTheme.light()` & `AppTheme.dark()`, 5 model Dart, serta skema 5 tabel + RLS + RPC di `supabase/`. | Aplikasi dapat dijalankan tanpa kredensial hardcode; `ThemeProvider` memuat preferensi tema dari `shared_preferences`. |
| **FR-02** | Welcome Screen, Registrasi, Login (Email + OAuth Google & Facebook) & Logout | Tap *Mulai/Masuk* di `WelcomeScreen`; Email/password (min 6 char), `full_name`, `username`, ATAU tap tombol logo bulat **Google / Facebook** | `WelcomeScreen` tampil pada peluncuran pertama (flag `rupaka_welcome_seen_v1`). Login/Register mendukung Email/Password dan `signInWithOAuth(OAuthProvider.google / .facebook, redirectTo: 'io.rupaka.app://login-callback/')`. Trigger DB `on_auth_user_created` otomatis membuat baris di `profiles` baik untuk akun email maupun OAuth. Logout menghapus sesi dan mengarahkan ke `LoginScreen`. | Sesi pengguna persisten; akun OAuth otomatis memiliki `profiles` valid tanpa error; error autentikasi tampil dalam Bahasa Indonesia. |
| **FR-03** | Navigasi Utama & Shared UI/Motion Kit | Tap item Bottom Navigation Bar / pemanggilan komponen bersama | `MainShellScreen` menyediakan 4 tab (`Explore`, `Publish`, `Aktivitas`, `Profil`). Shared kit di `lib/core/widgets/` menyediakan `RupakaShimmer`, `RupakaButton` (inline loading + haptic), `showRupakaSheet`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox` (`InteractiveViewer`), `WatermarkOverlay`, `LicenseBadge`, `RupakaEmptyState`, `RupakaErrorView`, dan `OfflineBanner`. | Perpindahan 4 tab mulus; seluruh 13 layar memakai loading shimmer, pop-up, toast, dan lightbox yang seragam di Light & Dark Mode. |
| **FR-04** | Profil Pengguna, Unggah QRIS & Toggle Tema | Edit `full_name`, `username`, `bio`, `city`, foto avatar, gambar QRIS (via `image_picker`), toggle Light/Dark Mode | Unggah avatar ke `rupaka-media/avatars/{uid}/` dan QRIS ke `rupaka-media/qris/{uid}/` (maks 5 MB, JPG/PNG). Simpan URL ke `profiles`. Toggle tema mengubah `ThemeMode` secara instan dan menyimpan ke `shared_preferences`. | Profil terbarui di database; status *"QRIS Terpasang"* tampil di profil; tema Light/Dark langsung berubah di seluruh layar. |
| **FR-05** | Halaman About Tim & Rilis APK | Tap menu *Tentang Rupaka* di Profil | Menampilkan deskripsi singkat Rupaka, versi aplikasi, dan daftar lengkap 5 anggota tim beserta NIM & peran. Build rilis memakai `--dart-define-from-file=env.json`. | Informasi 5 anggota tampil rapi; file `app-release.apk` terbentuk tanpa error. |

### 2.2. Modul 2 — Galeri Explore, Pencarian, Filter, GPS & Cache Offline (`Anggota 2 — I Kadek Brilianta Prawira Arta`)

| ID | Kebutuhan Fungsional | Input | Proses & Aturan Validasi | Output yang Diharapkan |
|---|---|---|---|---|
| **FR-06** | Pengambilan Katalog Karya Publik | Request muat awal / *pull-to-refresh* | Query `artworks` (`status IN ('active', 'sold_out')`) di-join dengan `profiles` (`full_name`, `username`, `avatar_url`, `city`), urut `created_at DESC`. | Daftar `ArtworkModel` tersedia di `ExploreProvider` lengkap dengan status loading/error. |
| **FR-07** | Tampilan Grid Galeri Explore | Daftar karya dari `ExploreProvider` | Render `GridView` 2 kolom menggunakan `ArtworkCard` (rasio pratinjau 4:3, judul maks 2 baris, nama kreator, `LicenseBadge`, harga `Gratis`/`Rp ...`, dan overlay badge `Sold Out` jika terjual). | Kartu tampil rapi di Light & Dark Mode; tap kartu menavigasi ke `ArtworkDetailScreen(artworkId)`. |
| **FR-08** | Pencarian & Filter Multi-Kriteria | Kata kunci pencarian, chip kategori (`Semua`, `Ilustrasi`, `Template`, `Fotografi`, `Preset`, `E-Book`), filter lisensi (`Semua`, `Personal`, `Komersial`, `Eksklusif`) | Filter dilakukan kombinasi query/client dengan debounce 350ms pada input pencarian (mencocokkan `title` dan `description` case-insensitive). | Hasil galeri langsung menyaring sesuai kombinasi kata kunci + kategori + lisensi; tombol *Reset Filter* tampil jika hasil kosong. |
| **FR-09** | Filter "Kreator Terdekat" via GPS | Aktivasi toggle *Kreator Terdekat* | Meminta izin lokasi via `LocationService` (`geolocator`). Menghitung jarak Haversine (km) antara posisi pengguna dan `(artworks.latitude, artworks.longitude)` pada karya yang memiliki koordinat, lalu mengurutkan dari terdekat. | Setiap kartu menampilkan label jarak (misal `2,4 km`); jika izin GPS ditolak, tampil pesan ramah tanpa crash dan daftar tetap normal. |
| **FR-10** | Cache Offline Galeri Explore | Respon sukses dari Supabase / kondisi tanpa jaringan | Setiap fetch sukses menyimpan maksimal 50 item terakhir sebagai JSON ke `shared_preferences` (`explore_cache_v1`), sementara gambar di-cache otomatis oleh `cached_network_image`. Saat fetch gagal karena offline, muat data dari cache. | Galeri terakhir + gambar tetap dapat dibuka saat offline dengan `OfflineBanner` informatif di bagian atas. |

### 2.3. Modul 3 — Form Publish, Upload Gambar/File Asli, GPS, Draf Lokal & Karyaku (`Anggota 3 — Ni Komang Tri Lindyasari`)

| ID | Kebutuhan Fungsional | Input | Proses & Aturan Validasi | Output yang Diharapkan |
|---|---|---|---|---|
| **FR-11** | Unggah Media & Penyimpanan Karya ke 2 Tabel | File pratinjau (`image_picker`), file asli (`file_picker`), metadata karya | Validasi ukuran (pratinjau maks 5 MB JPG/PNG; file asli maks 25 MB `PNG/JPG/JPEG/PDF/ZIP`). Upload pratinjau ke `rupaka-media/previews/{artworkId}/` dan file asli ke `rupaka-media/assets/{artworkId}/`. Insert baris ke `artworks` lalu `artwork_assets` (jika insert `artwork_assets` gagal, rollback hapus `artworks`). | Karya baru langsung aktif di Explore dan tautan file asli aman tersimpan di `artwork_assets`. |
| **FR-12** | Form Publish & Validasi 3 Lisensi | Judul (3–100 char), deskripsi (min 10 char), kategori (5 pilihan), `license_type`, `price`, pratinjau, file asli | Menggunakan `Form` + `GlobalKey<FormState>`. Saat `license_type == 'personal'`, field `price` otomatis diisi `0` dan dinonaktifkan. Saat `commercial` atau `exclusive`, `price` wajib integer `>= 1000` (Rp 1.000). Jika memilih berbayar tetapi kreator belum memasang QRIS, tampilkan peringatan dengan pintasan ke `QrisSetupScreen`. | Form menolak submit yang tidak valid dengan pesan error inline yang jelas; menampilkan progress indikator selama upload. |
| **FR-13** | Penandaan Lokasi GPS Saat Publish | Tap tombol *Deteksi Lokasi* | Mengambil koordinat `(latitude, longitude)` via `geolocator` dan nama kota (input editable/hasil geocoding opsional) untuk disimpan ke `artworks.city`, `latitude`, `longitude`. | Lokasi kreator tertampil pada form dan tersimpan bersama karya agar muncul di fitur *Kreator Terdekat*. |
| **FR-14** | Auto-Save & Pemulihan Draf Lokal | Perubahan input judul, deskripsi, kategori, lisensi, harga, kota | `DraftStorageService` menyimpan snapshot draf ke `shared_preferences` (`publish_draft_v1`) secara otomatis (debounce 500ms). Saat `PublishScreen` dibuka ulang dan ada draf, tampilkan `DraftBanner` (*Pulihkan* / *Hapus Draf*). Draf dihapus otomatis setelah publish sukses. | Pengguna tidak kehilangan isi form saat aplikasi ditutup mendadak. |
| **FR-15** | Pengelolaan Daftar "Karyaku" | Akses menu *Karyaku* dari tab Publish / Profil | Memuat seluruh `artworks` milik `auth.uid()` termasuk status `active`, `sold_out`, dan `archived`. Menyediakan aksi edit judul/deskripsi/harga (dilarang ubah harga jika `sold_out`) dan aksi arsipkan/aktifkan kembali (`archived` ↔ `active`, tidak berlaku untuk `sold_out`). | Kreator dapat memantau status seluruh karyanya dan mengelola katalog pribadinya secara mandiri. |

### 2.4. Modul 4 — Detail Karya Watermark, Lisensi, Klaim Gratis, Checkout QRIS & Notifikasi (`Anggota 4 — Gena Anggarani`)

| ID | Kebutuhan Fungsional | Input | Proses & Aturan Validasi | Output yang Diharapkan |
|---|---|---|---|---|
| **FR-16** | Detail Karya & Watermark Diagonal | `artworkId` | Memuat detail `artworks`, info kreator (`profiles`), status kepemilikan pengguna login (`orders`), dan daftar `reviews`. Jika `license_type != 'personal'` DAN pengguna bukan pemilik karya DAN belum memiliki order `approved`, tampilkan `WatermarkOverlay` diagonal (`RUPAKA • PREVIEW`) di atas pratinjau gambar. | Detail karya lengkap; pratinjau karya berbayar terlindungi watermark diagonal hingga pembelian disetujui. |
| **FR-17** | Ringkasan Hak Guna Lisensi | `artwork.licenseType` | `LicenseSummaryCard` menampilkan daftar poin hak yang boleh & tidak boleh dilakukan secara eksplisit untuk `Personal`, `Komersial`, atau `Eksklusif (1x Jual)`. | Pembeli memahami hak guna aset secara transparan sebelum mengklaim/membeli. |
| **FR-18** | Klaim Gratis + Traktir QRIS + Rekomendasi Berbayar | Tap *Klaim Gratis* pada karya `personal` (Rp 0) | Memanggil RPC `claim_free_artwork(p_artwork_id)` → mengembalikan `order` berstatus `approved` dan `license_code` (`RPK-YYYY-XXXXXX`). Memuat hingga 4 karya berbayar `active` lain milik kreator yang sama. | Modal sukses tampil menampilkan Kode Lisensi, tombol *Lihat Sertifikat*, tombol sukarela *"Traktir Kreator (QRIS)"* (membuka `TraktirQrisSheet` jika QRIS tersedia), dan rekomendasi karya berbayar kreator. |
| **FR-19** | Checkout QRIS & Unggah Bukti Transfer | Tap *Beli Lisensi* pada karya `commercial`/`exclusive` yang `active` | Menampilkan gambar QRIS kreator, nominal harga, ringkasan lisensi, dan pemilih gambar bukti transfer (`image_picker`). Validasi: karya masih `active`, kreator memiliki `qris_image_url`, bukti bayar wajib dipilih (maks 5 MB). Upload bukti ke `rupaka-media/payment-proofs/{orderId}/` lalu insert `orders` dengan `status = 'pending'`. | Pesanan `pending` tercatat; layar menampilkan status menunggu verifikasi kreator; tombol beli nonaktif jika karya `sold_out`. |
| **FR-20** | Notifikasi Lokal Pengingat Transaksi | Event sukses *Klaim Gratis* atau sukses *Kirim Bukti Bayar* | Meminta izin `POST_NOTIFICATIONS` (Android 13+) saat dibutuhkan, lalu memicu `LocalNotificationService.show(...)` untuk konfirmasi Kode Lisensi (klaim gratis) atau pengingat bukti bayar terkirim (checkout QRIS). | Notifikasi tampil di status bar Android dengan judul & deskripsi transaksi yang relevan. |

### 2.5. Modul 5 — Pesanan Masuk, Verifikasi Auto Sold Out, Koleksi RLS, Sertifikat Offline & Verified Review (`Anggota 5 — I Ketut Alit Junaedi Wardana`)

| ID | Kebutuhan Fungsional | Input | Proses & Aturan Validasi | Output yang Diharapkan |
|---|---|---|---|---|
| **FR-21** | Daftar Pesanan Masuk Kreator | Tab *Pesanan Masuk* pada layar Aktivitas | Memuat baris `orders` dengan `creator_id = auth.uid()` lengkap dengan data karya, pembeli, status (`pending`/`approved`/`rejected`), dan Signed URL gambar bukti transfer (dapat diperbesar). | Kreator dapat memfilter pesanan (`Semua`, `Menunggu`, `Disetujui`, `Ditolak`) dan memeriksa bukti bayar dengan jelas. |
| **FR-22** | Verifikasi Pesanan (Approve + Auto `sold_out` / Reject) | Tap *Setujui* atau *Tolak* + input `rejection_reason` | *Setujui* memanggil RPC `approve_rupaka_order(p_order_id)` (menerbitkan `RPK-YYYY-XXXXXX`; jika `exclusive`, atomik mengubah `artworks.status = 'sold_out'` & menolak pesanan `pending` lain). *Tolak* mewajibkan `rejection_reason` ≥ 5 karakter lalu memanggil RPC `reject_rupaka_order(p_order_id, p_reason)`. | Status pesanan terbarui secara konsisten; pada karya `exclusive`, karya langsung berstatus *Sold Out* di seluruh aplikasi. |
| **FR-23** | Koleksi Saya & Akses File Asli Terproteksi RLS | Tab *Koleksi Saya* pada layar Aktivitas | Memuat `orders` milik pembeli (`buyer_id = auth.uid()`, `status = 'approved'`). Saat pengguna klik *Unduh File Asli*, Repository membaca `artwork_assets` (lolos RLS Supabase) lalu membuat Signed URL sementara (60 detik) dari `rupaka-media` dan membukanya via `url_launcher`. | Hanya pembeli `approved` yang bisa memperoleh tautan unduhan file asli (`PNG/JPG/PDF/ZIP`); pengguna tanpa order `approved` ditolak di level database. |
| **FR-24** | Kartu Sertifikat Lisensi Offline | Tap *Lihat Sertifikat* pada item Koleksi | Setiap koleksi `approved` disinkronkan ke `shared_preferences` (`offline_certificates_v1`). `LicenseCertificateScreen` menampilkan Kode Lisensi (`RPK-YYYY-XXXXXX`, font `JetBrains Mono`), judul karya, nama kreator, nama pembeli, jenis lisensi, tanggal verifikasi, dan tombol salin kode. | Sertifikat lisensi tetap dapat dibuka dan dibaca secara penuh meskipun perangkat dalam mode pesawat / offline. |
| **FR-25** | Verified Review | Input rating (`1`–`5`) dan komentar (min 5 karakter) pada karya di *Koleksi Saya* / *Detail Karya* | Cek apakah pengguna memiliki `orders.status = 'approved'` dan belum menulis ulasan untuk `order_id` tersebut. Insert ke tabel `reviews` (terverifikasi ulang oleh RLS PostgreSQL). | Ulasan muncul di `ArtworkDetailScreen` dengan lencana *Pembeli Terverifikasi*; pengguna tanpa transaksi `approved` tidak melihat form ulasan dan ditolak jika mencoba insert. |

---

## 3. Kebutuhan Non-Fungsional (`NFR-01` – `NFR-08`)

| ID | Kategori | Spesifikasi Terukur |
|---|---|---|
| **NFR-01** | **Keamanan Aset & Database** | Seluruh 5 tabel wajib mengaktifkan RLS. Tidak ada query `SELECT` langsung ke `artwork_assets` yang mengembalikan data ke pengguna non-pemilik / non-`approved`. Storage bucket `rupaka-media` bersifat privat dengan akses Signed URL. |
| **NFR-02** | **Keamanan Kredensial** | Nol API key / URL Supabase hardcode di source code. Semua kredensial melalui `--dart-define-from-file=env.json` dan `env.json` tercatat di `.gitignore`. |
| **NFR-03** | **Integritas Transaksi** | Persetujuan karya `exclusive` menggunakan penguncian baris (`FOR UPDATE`) dalam RPC PostgreSQL sehingga mustahil terjadi *double-approval* (2 pembeli menyetujui karya eksklusif yang sama). |
| **NFR-04** | **Ketahanan Offline** | Galeri *Explore* terakhir (maks 50 item + gambar ter-cache), *Draf Form Publish*, preferensi tema Light/Dark, dan *Sertifikat Lisensi Offline* wajib tetap dapat diakses tanpa crash saat koneksi internet terputus. |
| **NFR-05** | **Performa UI** | Target frame rate mulus 60fps pada scrolling grid Explore (`ListView`/`GridView` builder + cache gambar); waktu respon aksi lokal (toggle tema, buka sertifikat offline) < 300ms. |
| **NFR-06** | **Aksesibilitas & Visual** | Rasio kontras teks memenuhi WCAG AA (≥ 4,5:1) pada Light Mode maupun Dark Mode; ukuran target sentuh tombol interaktif minimal `48dp × 48dp` dengan jarak minimal `8dp`. |
| **NFR-07** | **Kualitas Kode & Maintainability** | Kepatuhan penuh pola `Screen → Provider → Repository`; `flutter analyze` menghasilkan **0 error** dan **0 warning** baru; setiap PR lolos CI GitHub Actions (`flutter analyze` & `flutter test`). |
| **NFR-08** | **Kompatibilitas Ukuran File** | Batas unggah gambar (avatar, QRIS, pratinjau, bukti transfer) maksimal **5 MB** (`JPG`/`PNG`); batas unggah file asli karya maksimal **25 MB** (`PNG`/`JPG`/`PDF`/`ZIP`) dengan validasi sebelum upload. |

---

## 4. Matriks Izin Perangkat Android (API 33 / Android 13 – API 35 / Android 15)

| Fitur | Permission di `AndroidManifest.xml` | Runtime Permission Request | Catatan Kebijakan Android Modern |
|---|---|---|---|
| **Internet** | `INTERNET` | Tidak perlu | Wajib untuk koneksi Supabase |
| **Deep Link OAuth** | `<intent-filter>` scheme `io.rupaka.app`, host `login-callback` | Tidak perlu | Wajib pada `<activity>` utama agar callback login Google & Facebook kembali ke aplikasi Rupaka |
| **GPS / Lokasi** | `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Ya (`geolocator`) | Diminta hanya saat pengguna menekan *Deteksi Lokasi* atau mengaktifkan filter *Kreator Terdekat* |
| **Notifikasi Lokal** | `POST_NOTIFICATIONS`, `VIBRATE` | Ya (Android 13+ via `flutter_local_notifications`) | Diminta saat inisialisasi/sebelum notifikasi transaksi pertama |
| **Kamera / Galeri (`image_picker`)** | Tidak perlu `READ_MEDIA_IMAGES` | Ditangani Android Photo Picker bawaan | Hindari mendeklarasikan `READ_MEDIA_IMAGES` agar patuh standar Android 13+/14+ |
| **File Asli (`file_picker`)** | Tidak perlu `READ_EXTERNAL_STORAGE` | Ditangani Storage Access Framework (SAF) | Pengguna memilih `PNG/JPG/PDF/ZIP` langsung via picker sistem |

---

## 5. Matriks Penanganan Error & Edge Cases

| Skenario Edge Case | Perilaku Sistem yang Diwajibkan |
|---|---|
| Pengguna mengklik *Klaim Gratis* dua kali pada karya yang sama | RPC mendeteksi order `approved` sudah ada → mengembalikan pesan *"Karya ini sudah ada di Koleksi Saya"* tanpa duplikasi. |
| Kreator mencoba mengklaim/membeli karyanya sendiri | Tombol *Klaim/Beli* diganti dengan info *"Ini karya Anda"* + tombol *Kelola di Karyaku*; RLS & RPC juga menolak `buyer_id == creator_id`. |
| Dua pembeli mengirim bukti bayar untuk karya `exclusive` yang sama | Keduanya dapat masuk status `pending`. Saat kreator menyetujui Pembeli A via `approve_rupaka_order`, `artworks.status` menjadi `sold_out` dan order Pembeli B otomatis berubah menjadi `rejected` dengan alasan jelas. |
| Pembeli mencoba checkout karya berbayar padahal kreator belum upload QRIS | Sistem menampilkan peringatan *"Kreator belum melengkapi QRIS pembayaran"* dan menonaktifkan submit checkout. |
| Pengguna menolak izin GPS | Fitur *Kreator Terdekat* menonaktifkan filter jarak secara anggun + menampilkan *SnackBar* dengan tombol buka pengaturan/coba lagi; Explore tetap berfungsi normal. |
| Perangkat offline saat membuka Explore / Koleksi | Menampilkan `OfflineBanner` (*"Mode Offline — menampilkan data tersimpan"*), memuat data dari `shared_preferences`, dan menonaktifkan aksi mutasi yang memerlukan internet dengan pesan jelas. |
| Pengguna mengunggah file asli > 25 MB atau format tidak didukung (misal `.exe`) | Validasi sisi klien menolak sebelum upload dengan pesan *"Format yang didukung: PNG, JPG, PDF, ZIP (maks. 25 MB)"*. |
| Kreator menekan *Tolak Pesanan* tanpa mengisi alasan | Tombol konfirmasi tetap nonaktif / validasi form menolak hingga `rejection_reason` terisi minimal 5 karakter. |

---

## 6. Matriks Keterlacakan (Traceability Matrix)

| Modul | Pemilik | Kebutuhan Fungsional | Task ID |
|---|---|---|---|
| Fondasi, Auth, Navigasi, Profil QRIS, Tema & About | Rendi Wija Kusuma (`2415051045`) | `FR-01` – `FR-05` | `T01` – `T05` |
| Explore, Search, Filter, GPS & Cache Offline | I Kadek Brilianta Prawira Arta (`2415052013`) | `FR-06` – `FR-10` | `T06` – `T10` |
| Publish, Upload Gambar/File Asli, GPS, Draf & Karyaku | Ni Komang Tri Lindyasari (`2415051017`) | `FR-11` – `FR-15` | `T11` – `T15` |
| Detail Watermark, Lisensi, Klaim Gratis, Checkout & Notifikasi | Gena Anggarani (`2415051038`) | `FR-16` – `FR-20` | `T16` – `T20` |
| Pesanan Masuk, Verifikasi Auto Sold Out, Koleksi RLS, Sertifikat & Review | I Ketut Alit Junaedi Wardana (`2415051050`) | `FR-21` – `FR-25` | `T21` – `T25` |
