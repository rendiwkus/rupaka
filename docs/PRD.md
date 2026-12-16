# Product Requirements Document (PRD) — Rupaka

- **Versi:** 1.0 (Baseline Vibe Coding Tim)
- **Tanggal:** 16 Desember 2026
- **Target Rilis & Pengumpulan UAS:** 19 Desember 2026 (E-Learning Undiksha)
- **Repositori:** `https://github.com/rendiwkus/rupaka`
- **Stack:** Flutter (Dart `^3.14.0`, `provider`) + Supabase (Auth, PostgreSQL + RLS, Storage)

---

## 1. Ringkasan Produk & Masalah yang Diselesaikan

**Rupaka** adalah aplikasi mobile etalase dan *marketplace* karya digital kreatif (ilustrasi, *template* desain, fotografi, *preset*, dan *e-book*).

### Masalah Nyata
1. **Penyalahgunaan karya di media sosial:** Karya yang dibagikan terbuka mudah dicomot tanpa atribusi atau izin.
2. **Ketidakjelasan hak guna (lisensi):** Pembeli dan penikmat sering tidak tahu apakah suatu karya boleh dipakai untuk keperluan pribadi, komersial, atau kepemilikan tunggal.
3. **Rendahnya kepercayaan transaksi manual:** Transaksi via chat/QRIS tanpa pencatatan status, bukti bayar, dan sertifikat lisensi rentan perselisihan.

### Solusi Inti Rupaka
- **Satu Akun, Peran Ganda:** Setiap pengguna otomatis dapat bertindak sebagai **Kreator** (unggah karya gratis/berbayar, pasang QRIS, verifikasi pesanan) sekaligus **Pembeli/Penikmat** (jelajah galeri, klaim gratis, beli karya, simpan koleksi & sertifikat offline, beri *Verified Review*).
- **3 Tingkat Lisensi Eksplisit:** `Personal` (Gratis/Rp 0), `Komersial` (Berbayar), dan `Eksklusif` (Berbayar 1x jual, otomatis *Sold Out*).
- **Keamanan Aset di Level Database:** Katalog publik (`artworks`) dipisah dari tautan file asli (`artwork_assets`) yang dikunci *Row Level Security* (RLS) Supabase.
- **Bukti Hak Guna Terverifikasi:** Setiap klaim gratis atau pembelian yang disetujui menerbitkan **Kode Lisensi** unik (`RPK-YYYY-XXXXXX`) yang tersimpan sebagai **Sertifikat Lisensi Offline**.

---

## 2. Ruang Lingkup (In-Scope & Out-of-Scope)

### In-Scope (Wajib Selesai)
- Autentikasi email/password Supabase + profil pengguna + unggah gambar QRIS kreator.
- Galeri *Explore* dengan pencarian, filter kategori, filter lisensi/harga, filter **Kreator Terdekat (GPS)**, dan **Cache Offline**.
- Form *Publish* karya (pratinjau + file asli), pilih lisensi, deteksi lokasi GPS, **Draf Lokal**, dan halaman **Karyaku**.
- Halaman Detail Karya dengan **Watermark Diagonal** (untuk karya berbayar sebelum dimiliki), ringkasan hak lisensi, alur **Klaim Gratis** (+ tombol sukarela *"Traktir Kreator (QRIS)"* & rekomendasi karya berbayar kreator), layar **Checkout QRIS** + unggah bukti transfer, dan **Notifikasi Lokal**.
- Halaman **Pesanan Masuk** untuk kreator (Setujui / Tolak dengan alasan wajib + otomatis `sold_out` untuk `exclusive`).
- Halaman **Koleksi Saya** (akses `artwork_assets` via RLS), **Sertifikat Lisensi Offline**, dan **Verified Review** (khusus pembeli `approved`).
- Halaman *About* Tim dan rilis `app-release.apk`.

### Out-of-Scope (Dilarang Dikerjakan agar Fokus & Anti Over-Engineering)
- Payment gateway otomatis (Midtrans/Xendit) — pembayaran menggunakan QRIS kreator + verifikasi manual bukti transfer.
- Chat real-time antar pengguna.
- Sistem saldo/dompet internal atau penarikan dana (*escrow*).
- Versi Web/Desktop production (fokus utama Android APK).

---

## 3. Aturan Bisnis Inti (Single Source of Truth)

Semua anggota tim dan AI agent **wajib** mengimplementasikan aturan di bawah ini secara persis:

### 3.1. Tingkat Lisensi (`license_type`)

| Kode DB | Label UI | Harga (`price`) | Batas Pembeli | Alur Transaksi | Akses File Asli (`artwork_assets`) |
|---|---|---|---|---|---|
| `personal` | Personal (Gratis) | Wajib `0` | Tidak terbatas | Klaim instan → `orders.status = 'approved'` langsung → terbit `license_code` | Terbuka otomatis setelah klaim |
| `commercial` | Komersial | Wajib `> 0` | Tidak terbatas | Checkout QRIS → unggah bukti bayar → `pending` → kreator verifikasi (`approved`/`rejected`) | Terbuka setelah `approved` |
| `exclusive` | Eksklusif (1x Jual) | Wajib `> 0` | Maksimal **1** pembeli `approved` | Sama seperti `commercial`. Begitu kreator menyetujui 1 pesanan → `artworks.status` otomatis berubah menjadi `sold_out` | Terbuka untuk pembeli tunggal `approved` |

### 3.2. Format Kode Lisensi
- Format wajib: **`RPK-YYYY-XXXXXX`**
  - `RPK`: prefix tetap Rupaka.
  - `YYYY`: tahun 4 digit saat persetujuan (contoh: `2026`).
  - `XXXXXX`: 6 karakter alfanumerik kapital tanpa karakter ambigu (`0/O`, `1/I`) — contoh: `RPK-2026-A7K9M2`.
- Diterbitkan hanya ketika `orders.status` menjadi `approved` (baik lewat klaim gratis maupun persetujuan kreator).

### 3.3. Aturan Karya Gratis (`personal`)
- Tidak menampilkan watermark diagonal di pratinjau.
- Pengguna klik **"Klaim Gratis"** → sistem membuat baris di `orders` dengan `amount = 0`, `status = 'approved'`, `license_code = 'RPK-YYYY-XXXXXX'`, `verified_at = now()`.
- Memicu **Notifikasi Lokal** konfirmasi klaim berhasil.
- Menampilkan lembar/modal sukses berisi:
  1. Kode Lisensi & tombol buka **Koleksi Saya** / unduh aset.
  2. Tombol sukarela **"Traktir Kreator (QRIS)"** (muncul jika kreator sudah mengunggah `qris_image_url`).
  3. Daftar **Rekomendasi Karya Berbayar** milik kreator yang sama (maksimal 4 item `active`).

### 3.4. Aturan Karya Berbayar (`commercial` & `exclusive`)
- **Watermark Diagonal:** Selama pengguna belum memiliki `orders.status = 'approved'` untuk karya tersebut (dan bukan kreator pemiliknya), pratinjau gambar di halaman Detail wajib dilapisi *watermark* diagonal bertuliskan `RUPAKA • PREVIEW` menggunakan widget `WatermarkOverlay`.
- **Syarat Checkout:**
  - Karya harus berstatus `active` (jika `sold_out` atau `archived`, tombol beli dinonaktifkan).
  - Kreator harus sudah mengunggah `qris_image_url` (jika belum, tampilkan pesan bahwa kreator belum melengkapi QRIS).
  - Pembeli wajib mengunggah gambar bukti transfer (`payment_proof_url`) sebelum mengirim pesanan.
- **Setelah Kirim Bukti Bayar:**
  - Baris `orders` dibuat dengan `status = 'pending'`.
  - Memicu **Notifikasi Lokal** pengingat bahwa bukti bayar terkirim dan menunggu verifikasi kreator.

### 3.5. Aturan Verifikasi Pesanan oleh Kreator
- **Setujui (`approved`):**
  1. Generate `license_code` (`RPK-YYYY-XXXXXX`), set `status = 'approved'`, `verified_at = now()`.
  2. Jika `artworks.license_type == 'exclusive'`: ubah `artworks.status = 'sold_out'`, dan tolak otomatis pesanan `pending` lain (jika ada) untuk karya yang sama dengan alasan `"Karya eksklusif telah terjual kepada pembeli lain"`.
- **Tolak (`rejected`):**
  1. Kreator **wajib** mengisi `rejection_reason` (minimal 5 karakter, tidak boleh kosong).
  2. Set `status = 'rejected'`, `verified_at = now()`. File asli tetap terkunci.

### 3.6. Aturan Verified Review
- Hanya pembeli yang memiliki `orders.status = 'approved'` untuk suatu `artwork_id` yang boleh menulis ulasan (`rating` 1–5 dan `comment`).
- Maksimal **1 ulasan per transaksi (`order_id` unique)**.
- Kreator tidak dapat mengulas karyanya sendiri.
- Aturan ini wajib ditegakkan di **UI** dan di **RLS PostgreSQL**.

---

## 4. Integrasi 4 Fitur Perangkat Mobile

| Fitur Perangkat | Package Flutter | Digunakan Oleh Modul | Kegunaan Konkret |
|---|---|---|---|
| **Kamera / Galeri** | `image_picker` | Anggota 1, 3, 4 | Unggah foto profil & QRIS kreator, unggah pratinjau/file karya, unggah bukti transfer QRIS. |
| **GPS / Lokasi** | `geolocator` | Anggota 2, 3 | Menandai kota & koordinat saat *Publish* karya; menyaring *"Kreator Terdekat"* (jarak km) di *Explore*. |
| **Penyimpanan Lokal** | `shared_preferences` | Anggota 2, 3, 5 | Cache daftar galeri *Explore* saat offline; auto-save **Draf Form Publish**; simpan data **Koleksi & Sertifikat Lisensi Offline**. |
| **Notifikasi Lokal** | `flutter_local_notifications` | Anggota 4 | Notifikasi instan saat klaim gratis berhasil & pengingat saat bukti transfer QRIS berhasil dikirim. |

---

## 5. Kontrak Desain UI (Anti-Slop & Konsisten Lintas 5 Modul)

Seluruh layar wajib menggunakan token dari `lib/core/theme/app_colors.dart` dan `lib/core/theme/app_theme.dart`:

### Palet Warna Resmi Rupaka
| Token | Hex | Penggunaan |
|---|---|---|
| `AppColors.background` | `#FAF8F5` | Latar belakang utama layar (Warm Paper) |
| `AppColors.surface` | `#FFFFFF` | Permukaan kartu, sheet, dan input |
| `AppColors.border` | `#E7E2DA` | Garis tepi `1px` untuk kartu dan pemisah |
| `AppColors.textPrimary` | `#18181B` | Judul, teks utama, ikon aktif |
| `AppColors.textSecondary` | `#52525B` | Deskripsi, metadata, label sekunder |
| `AppColors.primary` | `#C84B31` | Tombol aksi utama, tab aktif, identitas Rupaka (Terracotta) |
| `AppColors.success` | `#1B6B52` | Status `approved`, badge `Personal (Gratis)`, Verified Review |
| `AppColors.warning` | `#B45309` | Status `pending`, label `Eksklusif` |
| `AppColors.danger` | `#B91C1C` | Status `rejected`, badge `Sold Out`, pesan error |

### Aturan Visual Wajib
1. **Satu fokus utama per layar** — hindari menumpuk terlalu banyak widget berat dalam satu tampilan.
2. **Tanpa *nested cards*** — jangan menaruh `Card` di dalam `Card`.
3. **Tanpa gradien generik** (terutama gradien ungu-biru) dan **tanpa emoji sebagai ikon UI** (gunakan Material Icons).
4. **Tanpa data/metrik palsu** — jangan menampilkan angka "10k+ kreator" atau rating dummy.
5. **Radius & Spacing seragam:** radius kartu `12`, radius tombol/input `10`, padding layar horizontal `16`, jarak antar bagian `16`–`24`.
6. **4 State Wajib:** Setiap layar yang memuat data harus menangani `Loading`, `Empty`, `Error` (dengan tombol *Coba Lagi*), dan `Offline Banner` (khusus Explore & Koleksi/Sertifikat).

---

## 6. Navigasi Utama Aplikasi

Bottom Navigation Bar (`MainShellScreen`, 4 tab):
1. **Explore** (`ExploreScreen` — Anggota 2)
2. **Publish** (`PublishScreen` + akses ke `MyArtworksScreen` — Anggota 3)
3. **Aktivitas** (`CollectionScreen` & `IncomingOrdersScreen` via TabBar — Anggota 5)
4. **Profil** (`ProfileScreen` + akses `QrisSetupScreen` & `AboutScreen` — Anggota 1)

Alur layar sekunder:
- Tap kartu karya di *Explore* → `ArtworkDetailScreen` (Anggota 4) → `CheckoutQrisScreen` (jika berbayar) atau Modal Klaim Gratis (jika gratis).
- Tap item di *Koleksi Saya* → `LicenseCertificateScreen` (Anggota 5, bisa dibuka offline) + unduh file asli + form *Verified Review*.

---

## 7. Spesifikasi Fitur & Kriteria Penerimaan Per Modul

### Modul 1 — Fondasi, Auth, Navigasi, Profil & Rilis (Anggota 1 - Ketua)
- **Folder:** `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`
- **Kriteria Penerimaan:**
  - Aplikasi berjalan dengan `flutter run --dart-define-from-file=env.json` tanpa kredensial hardcode.
  - Register otomatis membuat baris di tabel `profiles`; Login/Logout menjaga sesi Supabase dengan benar.
  - Pengguna dapat mengedit `full_name`, `username`, `bio`, `city`, foto profil, dan mengunggah gambar QRIS ke `rupaka-media/qris/{user_id}/`.
  - Halaman *About* menampilkan nama & peran 5 anggota tim Rupaka.
  - `flutter build apk --release` menghasilkan `app-release.apk` yang siap dipasang.

### Modul 2 — Galeri Explore, Pencarian, Filter GPS & Cache Offline (Anggota 2)
- **Folder:** `lib/features/explore/`
- **Kriteria Penerimaan:**
  - Menampilkan daftar karya dari tabel `artworks` (status `active` dan `sold_out`) lengkap dengan pratinjau, judul, nama kreator, badge lisensi, dan harga (`Gratis` / `Rp ...`).
  - Pencarian real-time/submit berdasarkan judul & deskripsi, filter kategori (5 kategori), serta filter jenis lisensi.
  - Toggle **"Kreator Terdekat"** menggunakan `geolocator` untuk mengurutkan/menyaring karya berdasarkan jarak (km) dari lokasi pengguna.
  - Data galeri terakhir disimpan ke `shared_preferences`; saat internet mati, daftar karya terakhir tetap tampil beserta banner informasi mode offline.

### Modul 3 — Form Publish, Upload, GPS, Draf Lokal & Karyaku (Anggota 3)
- **Folder:** `lib/features/publish/`
- **Kriteria Penerimaan:**
  - Form unggah menerima: gambar pratinjau, file asli karya, judul, deskripsi, kategori, jenis lisensi (`personal`/`commercial`/`exclusive`), dan harga (otomatis `0` & terkunci saat `personal`, wajib `> 0` saat berbayar).
  - Tombol **"Deteksi Lokasi"** mengisi kota dan koordinat (`latitude`, `longitude`) dari GPS perangkat.
  - Perubahan form otomatis tersimpan sebagai **Draf Lokal** di `shared_preferences` dan dapat dipulihkan saat membuka ulang form (serta dihapus otomatis setelah berhasil publish).
  - Submit mengunggah pratinjau ke `rupaka-media/previews/` dan file asli ke `rupaka-media/assets/`, lalu insert ke `artworks` dan `artwork_assets`.
  - Halaman **Karyaku** menampilkan seluruh karya milik pengguna login dengan opsi ubah judul/deskripsi/harga atau arsipkan (`archived`).

### Modul 4 — Detail Karya, Watermark, Klaim Gratis, Checkout QRIS & Notifikasi (Anggota 4)
- **Folder:** `lib/features/detail_checkout/`
- **Kriteria Penerimaan:**
  - Karya berbayar menampilkan pratinjau dengan `WatermarkOverlay` diagonal jika pengguna bukan pemilik dan belum berstatus `approved`.
  - Menampilkan `LicenseSummaryCard` yang jelas sesuai `license_type` dan daftar ulasan terverifikasi.
  - Karya `personal` (Rp 0) dapat diklaim instan → menerbitkan `RPK-YYYY-XXXXXX`, memicu notifikasi lokal, dan menampilkan tombol *"Traktir Kreator (QRIS)"* + rekomendasi karya berbayar kreator tersebut.
  - Karya berbayar mengarah ke `CheckoutQrisScreen`: menampilkan gambar QRIS kreator, nominal harga, unggah bukti transfer ke `rupaka-media/payment-proofs/`, membuat order `pending`, dan memicu notifikasi lokal.
  - Karya `sold_out` menampilkan badge *Sold Out* dan menonaktifkan tombol beli.

### Modul 5 — Pesanan Masuk, Koleksi Saya (RLS), Sertifikat Offline & Verified Review (Anggota 5)
- **Folder:** `lib/features/orders_collection/`
- **Kriteria Penerimaan:**
  - Halaman **Pesanan Masuk** menampilkan pesanan masuk untuk karya milik kreator login, termasuk pratinjau gambar bukti transfer.
  - Aksi **Setujui** mengisi `license_code` (`RPK-YYYY-XXXXXX`), `status = 'approved'`, `verified_at = now()`, dan khusus `exclusive` otomatis mengubah `artworks.status = 'sold_out'`.
  - Aksi **Tolak** mewajibkan `rejection_reason` sebelum mengubah `status = 'rejected'`.
  - Halaman **Koleksi Saya** menampilkan karya milik pembeli (`orders.status = 'approved'`) dan mengambil `file_url` dari `artwork_assets` (yang hanya terbuka via RLS).
  - Kartu **Sertifikat Lisensi Offline** tersimpan di `shared_preferences` dan tetap dapat dibuka lengkap dengan Kode Lisensi saat perangkat tanpa koneksi internet.
  - Form **Verified Review** hanya aktif untuk pesanan `approved` yang belum diulas, menyimpan `rating` (1–5) dan `comment` ke tabel `reviews`.

---

## 8. Paket Flutter yang Disepakati (`pubspec.yaml`)

Agar tidak terjadi konflik dependensi, paket utama yang digunakan bersama:
- `supabase_flutter` — Auth, Database, Storage
- `provider` — State management (`ChangeNotifier`)
- `image_picker` — Kamera & Galeri
- `geolocator` — GPS & perhitungan jarak
- `shared_preferences` — Cache offline, draf form, sertifikat offline
- `flutter_local_notifications` — Notifikasi lokal
- `intl` — Format rupiah (`Rp`) dan tanggal Indonesia
- `url_launcher` — Membuka tautan unduhan file asli / tautan eksternal

---

## 9. Target Pengumpulan UAS (19 Desember 2026)

1. **PDF Worksheet** (dokumentasi analisis, PRD, arsitektur, dan log AI Alur 11b).
2. **Tautan Repositori GitHub** (`https://github.com/rendiwkus/rupaka`) dengan riwayat commit & PR dari kelima anggota.
3. **File Rilis `app-release.apk`** (GitHub Releases / lampiran pengumpulan).
4. **Video Demo 5–6 Menit** yang mendemonstrasikan seluruh alur utama (Auth, Explore + GPS + Offline, Publish + Draf, Detail Watermark + Klaim Gratis + Checkout QRIS + Notifikasi, Verifikasi Pesanan + Auto Sold Out + Koleksi RLS + Sertifikat Offline + Verified Review).
