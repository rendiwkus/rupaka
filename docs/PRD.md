# Product Requirements Document (PRD) — Rupaka

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Versi:** 2.0 (Konsisten dengan SRS, SDD, UI/UX Flow, dan Task Breakdown)
- **Tanggal:** 16 Desember 2026
- **Target Pengumpulan UAS:** 19 Desember 2026 (E-Learning Undiksha)
- **Repositori:** `https://github.com/rendiwkus/rupaka`
- **Stack:** Flutter (Dart `^3.14.0`, `provider`) + Supabase (Auth, PostgreSQL + RLS + RPC, Storage `rupaka-media`)

---

## 1. Tim Pengembang & Pembagian Modul

| Anggota | Nama Lengkap | NIM | Modul & Tanggung Jawab | Folder Kepemilikan | Task |
|---|---|---|---|---|---|
| **Anggota 1 (Ketua)** | **Rendi Wija Kusuma** | `2415051045` | Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About Tim & Rilis APK | `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml` | `T01`–`T05` |
| **Anggota 2** | **I Kadek Brilianta Prawira Arta** | `2415052013` | Galeri Explore, Pencarian, Filter Kategori/Lisensi, GPS Kreator Terdekat & Cache Offline | `lib/features/explore/` | `T06`–`T10` |
| **Anggota 3** | **Ni Komang Tri Lindyasari** | `2415051017` | Form Publish, Upload Pratinjau (`image_picker`) & File Asli (`file_picker`), GPS, Draf Lokal & Karyaku | `lib/features/publish/` | `T11`–`T15` |
| **Anggota 4** | **Gena Anggarani** | `2415051038` | Detail Karya Watermark Diagonal, Ringkasan Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal | `lib/features/detail_checkout/` | `T16`–`T20` |
| **Anggota 5** | **I Ketut Alit Junaedi Wardana** | `2415051050` | Pesanan Masuk (Verifikasi RPC + Auto `sold_out`), Koleksi Saya (RLS + Signed URL), Sertifikat Offline & Verified Review | `lib/features/orders_collection/` | `T21`–`T25` |

---

## 2. Ringkasan Produk & Masalah yang Diselesaikan

**Rupaka** adalah aplikasi mobile etalase dan *marketplace* karya digital kreatif untuk 5 kategori aset: **Ilustrasi**, **Template Desain**, **Fotografi**, **Preset**, dan **E-Book**.

### Masalah Nyata
1. **Penyalahgunaan karya di media sosial:** Karya yang dibagikan terbuka mudah dicomot ulang tanpa atribusi maupun izin.
2. **Ketidakjelasan hak guna (lisensi):** Penikmat dan pembeli tidak tahu apakah suatu karya boleh dipakai pribadi, untuk kebutuhan komersial, atau dibeli secara eksklusif.
3. **Rendahnya kepercayaan transaksi manual:** Transaksi manual via chat/QRIS tanpa status pesanan yang jelas, bukti lisensi, dan proteksi file asli rentan perselisihan.

### Solusi Inti Rupaka
- **Satu Akun, Peran Ganda:** Satu akun pengguna dapat langsung berperan sebagai **Kreator** (unggah karya gratis/berbayar, pasang QRIS, verifikasi pesanan) sekaligus **Pembeli/Penikmat** (jelajah galeri, klaim gratis, beli karya berbayar, simpan koleksi & sertifikat offline, tulis *Verified Review*).
- **3 Tingkat Lisensi Eksplisit:** `Personal` (Gratis / Rp 0), `Komersial` (Berbayar, multi-pembeli), dan `Eksklusif` (Berbayar, 1x jual → otomatis *Sold Out*).
- **Keamanan Aset di Level Database:** Katalog publik (`artworks`) dipisah dari tautan file asli (`artwork_assets`) yang dikunci *Row Level Security* (RLS) PostgreSQL serta Signed URL sementara di Storage `rupaka-media`.
- **Bukti Hak Guna Offline:** Setiap klaim gratis maupun pembelian yang disetujui menerbitkan **Kode Lisensi** unik (`RPK-YYYY-XXXXXX`) yang tersimpan lokal sebagai **Sertifikat Lisensi Offline**.

---

## 3. Ruang Lingkup (In-Scope & Out-of-Scope)

### In-Scope (Wajib Selesai)
- **Welcome Screen** (*Living Gallery Marquee* 2 baris + slogan *"Karya nyata. Lisensi jelas."*) sebelum Login/Register.
- Autentikasi **Email/Password + OAuth Google & Facebook** (tombol logo bulat via Supabase OAuth + trigger auto-create `profiles`) + profil pengguna + unggah gambar QRIS kreator + **toggle Light Mode & Dark Mode** di halaman Profil.
- **Sistem Animasi, Shimmer Loading & Pop-up Terpusat** (`RupakaShimmer`, `RupakaButton`, `showRupakaSheet`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox`) di `lib/core/widgets/` agar seluruh 13 layar tampil konsisten kelas studio.
- Galeri *Explore* dengan pencarian, filter kategori (5 kategori), filter lisensi/harga, filter **Kreator Terdekat (GPS)**, dan **Cache Offline** (metadata + cache gambar).
- Form *Publish* karya: pratinjau gambar (`image_picker`), file asli gambar/dokumen/arsip (`PNG`, `JPG`, `PDF`, `ZIP` via `file_picker`), 3 pilihan lisensi, deteksi lokasi GPS, **Draf Lokal**, dan pengelolaan **Karyaku**.
- Halaman Detail Karya dengan **Watermark Diagonal** (`RUPAKA • PREVIEW`) pada karya berbayar yang belum dimiliki, ringkasan hak lisensi, alur **Klaim Gratis** (+ tombol sukarela *"Traktir Kreator (QRIS)"* & rekomendasi karya berbayar kreator), layar **Checkout QRIS** + unggah bukti transfer, dan **Notifikasi Lokal**.
- Halaman **Pesanan Masuk** untuk kreator (Setujui / Tolak dengan alasan wajib + otomatis `sold_out` untuk `exclusive` via RPC atomik).
- Halaman **Koleksi Saya** (akses `artwork_assets` via RLS + Signed URL), **Sertifikat Lisensi Offline**, dan **Verified Review** (khusus pembeli `approved`).
- Halaman *About* Tim (daftar 5 anggota + NIM) dan build rilis `app-release.apk`.

### Out-of-Scope (Dilarang Dikerjakan — Prinsip Ponytail)
- **Sign in with Apple** (membutuhkan Apple Developer Program berbayar \$99/tahun — fokus ke Email + Google + Facebook).
- Payment gateway otomatis (Midtrans/Xendit) — pembayaran memakai QRIS kreator + verifikasi manual bukti transfer.
- Chat real-time antar pengguna.
- Dompet internal / *escrow* / pencairan saldo otomatis.
- Target produksi Web/Desktop (prioritas utama adalah Android APK).

---

## 4. Aturan Bisnis Inti (Single Source of Truth)

Aturan berikut wajib identik di seluruh kode UI, Provider, Repository, RLS, dan RPC PostgreSQL:

### 4.1. Tingkat Lisensi (`license_type`)

| Kode DB | Label UI | Harga (`price`) | Batas Pembeli | Alur Transaksi | Akses File Asli (`artwork_assets`) |
|---|---|---|---|---|---|
| `personal` | Personal (Gratis) | Wajib `0` | Tidak terbatas | Klaim instan via RPC `claim_free_artwork` → `orders.status = 'approved'` + terbit `license_code` | Terbuka otomatis setelah klaim |
| `commercial` | Komersial | Wajib `> 0` | Tidak terbatas | Checkout QRIS → unggah bukti bayar → `pending` → kreator verifikasi via RPC (`approved`/`rejected`) | Terbuka setelah `approved` |
| `exclusive` | Eksklusif (1x Jual) | Wajib `> 0` | Maksimal **1** pembeli `approved` | Sama seperti `commercial`. Saat kreator menyetujui 1 pesanan via RPC `approve_rupaka_order` → `artworks.status` otomatis berubah menjadi `sold_out` dan pesanan `pending` lain otomatis ditolak | Terbuka untuk pembeli tunggal `approved` |

### 4.2. Format Kode Lisensi
- Format wajib: **`RPK-YYYY-XXXXXX`**
  - `RPK`: prefix tetap Rupaka.
  - `YYYY`: tahun 4 digit saat disetujui (contoh `2026`).
  - `XXXXXX`: 6 karakter alfanumerik kapital tanpa karakter ambigu (`0/O`, `1/I`) — contoh `RPK-2026-A7K9M2`.
- Diterbitkan di sisi database saat `orders.status` menjadi `approved`.

### 4.3. Aturan Karya Gratis (`personal`)
- Pratinjau tidak diberi watermark diagonal.
- Pembeli tidak dapat mengklaim karyanya sendiri dan tidak dapat mengklaim karya gratis yang sama dua kali.
- Klik **"Klaim Gratis"** memanggil RPC `claim_free_artwork(p_artwork_id)` → membuat baris `orders` (`amount = 0`, `status = 'approved'`, `license_code = 'RPK-YYYY-XXXXXX'`, `verified_at = now()`).
- Memicu **Notifikasi Lokal** konfirmasi klaim berhasil.
- Menampilkan modal/sheet sukses berisi:
  1. Kode Lisensi & tombol buka **Koleksi Saya** / **Sertifikat Lisensi**.
  2. Tombol sukarela **"Traktir Kreator (QRIS)"** (aktif jika kreator memiliki `qris_image_url`).
  3. Daftar **Rekomendasi Karya Berbayar** milik kreator yang sama (maksimal 4 item `active`).

### 4.4. Aturan Karya Berbayar (`commercial` & `exclusive`)
- **Watermark Diagonal:** Jika karya berbayar dan pengguna login bukan kreator pemilik serta belum memiliki order `approved`, pratinjau di Detail Karya wajib dilapisi `WatermarkOverlay` bertuliskan `RUPAKA • PREVIEW`.
- **Syarat Checkout:**
  - `artworks.status == 'active'` (jika `sold_out` atau `archived`, tombol beli nonaktif).
  - Pembeli bukan `creator_id` karya tersebut.
  - Kreator sudah mengunggah `qris_image_url`.
  - Pembeli wajib mengunggah bukti transfer (`payment_proof_url`) sebelum submit.
- **Setelah Submit Checkout:** Baris `orders` dibuat dengan `status = 'pending'`, lalu memicu **Notifikasi Lokal** pengingat pengiriman bukti bayar.

### 4.5. Aturan Verifikasi Pesanan oleh Kreator
- **Setujui (`approve_rupaka_order`):**
  1. Mengunci baris `artworks` (`FOR UPDATE`) untuk mencegah dua pesanan `exclusive` lolos bersamaan.
  2. Menerbitkan `license_code` (`RPK-YYYY-XXXXXX`), mengubah `status = 'approved'`, `verified_at = now()`.
  3. Khusus `exclusive`: mengubah `artworks.status = 'sold_out'` dan menolak otomatis pesanan `pending` lainnya untuk `artwork_id` yang sama dengan alasan `"Karya eksklusif telah terjual kepada pembeli lain"`.
- **Tolak (`reject_rupaka_order`):**
  1. Kreator **wajib** mengisi `rejection_reason` (minimal 5 karakter).
  2. Mengubah `status = 'rejected'`, `verified_at = now()`. File asli tetap terkunci.

### 4.6. Aturan Verified Review
- Hanya pembeli dengan `orders.status = 'approved'` pada karya terkait yang dapat memberi rating (`1`–`5`) dan komentar (`comment`).
- Maksimal **1 ulasan per `order_id`** (`UNIQUE`).
- Kreator dilarang mengulas karyanya sendiri.
- Ditegakkan di lapisan UI **dan** kebijakan RLS PostgreSQL.

---

## 5. Integrasi 4 Fitur Perangkat Mobile

| Fitur Perangkat | Package Flutter | Modul Pengguna | Kegunaan Konkret |
|---|---|---|---|
| **Kamera / Galeri & File** | `image_picker`, `file_picker` | Anggota 1, 3, 4 | Avatar & QRIS kreator, gambar pratinjau karya, file asli (`PNG/JPG/PDF/ZIP`), dan bukti transfer QRIS. |
| **GPS / Lokasi** | `geolocator` | Anggota 2, 3 | Menandai kota & koordinat saat *Publish*; menghitung jarak (km) & menyaring *"Kreator Terdekat"* di *Explore*. |
| **Penyimpanan Lokal** | `shared_preferences` (+ cache gambar `cached_network_image`) | Anggota 1, 2, 3, 5 | Preferensi tema Light/Dark; cache galeri *Explore* offline; auto-save **Draf Form Publish**; penyimpanan **Koleksi & Sertifikat Lisensi Offline**. |
| **Notifikasi Lokal** | `flutter_local_notifications` | Anggota 4 | Notifikasi instan saat klaim gratis berhasil & saat bukti transfer QRIS terkirim. |

---

## 6. Standar Desain UI & Motion (Ringkasan — Detail di `docs/UI_UX_FLOW.md`)

- **Logo Resmi:** `assets/images/rupaka_logo.jpg` (identitas warna ikon `#2F6B3F` & `#7FB77E`, latar `#FFF6C0`).
- **Tema Ganda:** Mendukung **Light Mode** (*Botanical Cream*: latar `#FFF6C0`, permukaan `#FFFDF2`, aksen utama Forest Green `#2F6B3F`, aksen sekunder Sage `#7FB77E`) dan **Dark Mode** (*Deep Forest Night*: latar `#111813`, permukaan `#19241D`, aksen utama Sage `#7FB77E`, aksen sekunder Forest Green `#2F6B3F`) dengan toggle di halaman Profil.
- **Tipografi:** `Space Grotesk` (judul/heading), `Archivo` (body/label), `JetBrains Mono` (Kode Lisensi `RPK-YYYY-XXXXXX` & nominal Rupiah).
- **Animasi, Loading & Pop-up Seragam:** Memakai *Shared UI & Motion Kit* di `lib/core/widgets/` (Shimmer Skeleton, tombol dengan loading + haptic bawaan, Modal Bottom Sheet, Confirmation Dialog khusus aksi kritis, Floating Toast, Full-Screen Lightbox `InteractiveViewer`, Hero transition, dan Upload Progress 3 tahap).
- **Anti-Slop:** Dilarang hardcode warna hex di fitur, dilarang gradien ungu-biru AI, dilarang *nested cards*, dilarang emoji sebagai ikon UI, dilarang metrik palsu. Wajib menangani 4 state (`Loading`, `Empty`, `Error` + *Coba Lagi*, `Offline Banner`).

---

## 7. Paket Flutter Resmi (`pubspec.yaml`)

| Package | Kegunaan |
|---|---|
| `supabase_flutter` | Autentikasi, PostgREST, RPC, dan Storage `rupaka-media` |
| `provider` | State management (`ChangeNotifier` + `ThemeProvider`) |
| `image_picker` | Pemilihan gambar dari Kamera/Galeri (avatar, QRIS, pratinjau, bukti bayar) |
| `file_picker` | Pemilihan file asli karya (`PNG`, `JPG`, `PDF`, `ZIP`) |
| `geolocator` | Koordinat GPS & kalkulasi jarak Haversine |
| `shared_preferences` | Penyimpanan lokal (tema, cache Explore, draf Publish, sertifikat offline) |
| `cached_network_image` | Cache gambar pratinjau lokal agar tampil mulus saat offline |
| `flutter_local_notifications` | Notifikasi lokal Android (termasuk izin `POST_NOTIFICATIONS` Android 13+) |
| `google_fonts` | Tipografi `Space Grotesk`, `Archivo`, `JetBrains Mono` |
| `intl` | Format mata uang Rupiah (`Rp`) & tanggal Indonesia |
| `url_launcher` | Membuka tautan unduhan Signed URL file asli |

---

## 8. Kriteria Penerimaan Tingkat Produk & Target Pengumpulan UAS

Pengumpulan di E-Learning Undiksha paling lambat **19 Desember 2026** mencakup:
1. **PDF Worksheet** (analisis, PRD, SRS, SDD, UI/UX Flow, dan log AI Alur 11b).
2. **Tautan Repositori GitHub** (`https://github.com/rendiwkus/rupaka`) dengan kontribusi commit/PR dari seluruh 5 anggota.
3. **Rilis `app-release.apk`** yang sudah teruji pada perangkat Android (Light & Dark Mode, online & offline).
4. **Video Demo 5–6 Menit** menampilkan alur utuh dari Auth → Explore + GPS + Offline → Publish (`PNG/JPG/PDF/ZIP`) + Draf → Detail Watermark + Klaim Gratis + Traktir QRIS + Checkout QRIS + Notifikasi → Verifikasi Pesanan + Auto `sold_out` + Koleksi RLS + Sertifikat Offline + Verified Review.
