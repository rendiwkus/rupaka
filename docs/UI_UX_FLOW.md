# UI/UX Flow & Design System — Rupaka

- **Mata Kuliah / Institusi:** UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)
- **Versi:** 1.0 (Light Mode & Dark Mode)
- **Tanggal:** 16 Desember 2026
- **Acuan Skill:** `ui-ux-pro-max`, `design-taste-frontend`, `hallmark`, `ponytail`

---

## 1. Design Read & Arah Visual (Anti-Slop)

> **Design Read:** *Galeri digital sekaligus marketplace karya kreatif mahasiswa & kreator muda Indonesia, dengan bahasa visual **Editorial Botanical Studio** (selaras dengan logo resmi `assets/images/rupaka_logo.jpg`) — bersih, hangat, berkarakter Nusantara, fokus pada karya visual (content-first), berborder tipis 1px, mendukung **Light Mode (Botanical Cream `#FFF6C0`)** dan **Dark Mode (Deep Forest Night `#111813`)**, serta menekankan kejelasan lisensi & kepercayaan transaksi.*

### Dials Desain (Konsisten Lintas 5 Modul)
- **Visual Direction:** Gallery-first, tenang, dan terpercaya (bukan gaya SaaS neon atau e-commerce penuh banner promo).
- **Density:** Seimbang (padding horizontal `16dp`, jarak antar-kartu `12dp`, jarak antar-seksi `20dp`–`24dp`).
- **Motion:** Halus & fungsional (`150ms`–`220ms` ease-out untuk transisi tab/sheet/tema; tanpa animasi *loop* dekoratif yang mengganggu).

---

## 2. Design Tokens — Light Mode & Dark Mode (WCAG AA ≥ 4,5:1)

Seluruh widget fitur **wajib** mengambil warna dari `Theme.of(context)` / ekstensi `RupakaColors` (`lib/core/theme/app_colors.dart`), **bukan** hardcode hex di widget.

### 2.1. Palet Warna Resmi (Selaras Logo `#2F6B3F`, `#7FB77E`, `#FFF6C0`)

| Token Semantik | Light Mode (*Botanical Cream*) | Dark Mode (*Deep Forest Night*) | Kontras | Penggunaan |
|---|---|---|---|---|
| `background` | `#FFF6C0` | `#111813` | Basis | Latar belakang Scaffold utama (menyatu dengan latar logo) |
| `surface` | `#FFFDF2` | `#19241D` | Basis | Kartu karya, bottom sheet, input field, dialog |
| `surfaceVariant` | `#F5EBA8` | `#233228` | Basis | Filter chip non-aktif, placeholder thumbnail, banner sekunder |
| `border` | `#E4D88F` | `#2F4235` | Subtle | Garis tepi `1px` kartu, input, dan divider |
| `textPrimary` | `#16241B` | `#F5F6EC` | > 13:1 | Judul layar, judul karya, teks utama, ikon aktif |
| `textSecondary` | `#465C4E` | `#A7BBA9` | ≥ 6.2:1 | Nama kreator, deskripsi, metadata jarak/tanggal |
| `primary` | `#2F6B3F` | `#7FB77E` | ≥ 6.4:1 | **Warna Ikon Utama** — tombol CTA utama, tab aktif, identitas Rupaka |
| `secondary` | `#7FB77E` | `#2F6B3F` | Brand | **Warna Ikon Sekunder** — aksen dekoratif & highlight halus |
| `onPrimary` | `#FFFFFF` | `#0F1A13` | ≥ 6.4:1 | Teks/ikon di atas `primary` |
| `success` | `#2F6B3F` | `#7FB77E` | ≥ 6.4:1 | Badge `Personal (Gratis)`, status `Approved`, lencana *Verified Review* |
| `warning` | `#A15C07` | `#F5C451` | ≥ 5.0:1 | Status `Pending`, badge `Eksklusif (1x Jual)`, *Offline Banner* |
| `danger` | `#B91C1C` | `#F87171` | ≥ 6.5:1 | Status `Rejected`, badge `Sold Out`, error validasi form |
| `shimmerBase` | `#EFE49E` | `#233228` | Subtle | Warna dasar skeleton shimmer |
| `shimmerHighlight` | `#FFFBE0` | `#304336` | Subtle | Warna kilau skeleton shimmer |

### 2.2. Skala Tipografi (`google_fonts`)

| Gaya | Font Family | Ukuran / Weight | Line Height | Kegunaan |
|---|---|---|---|---|
| `displayTitle` | `Space Grotesk` | `22sp` / SemiBold (600) | `1.25` | Judul layar utama & judul karya di halaman Detail |
| `sectionTitle` | `Space Grotesk` | `17sp` / SemiBold (600) | `1.3` | Header seksi (Ringkasan Lisensi, Ulasan, Rekomendasi) |
| `cardTitle` | `Space Grotesk` | `14sp` / SemiBold (600) | `1.3` | Judul karya pada grid Explore (maks 2 baris + ellipsis) |
| `body` | `Archivo` | `14sp` / Regular (400) | `1.5` | Deskripsi karya, alasan penolakan, isi ulasan |
| `caption` | `Archivo` | `12sp` / Medium (500) | `1.35` | Nama kreator, kota/jarak km, badge lisensi, tanggal |
| `monoCode` | `JetBrains Mono` | `14sp`–`18sp` / SemiBold (600) | `1.2` | **Kode Lisensi (`RPK-YYYY-XXXXXX`)** & nominal harga Rupiah |

### 2.3. Spacing, Radius & Aksesibilitas Mobile
- **Radius:** Kartu `12dp`, Tombol & Input `10dp`, Chip/Badge `8dp`, Bottom Sheet atas `20dp`.
- **Elevasi:** Gunakan `elevation: 0` + `BorderSide(color: border, width: 1)` untuk semua kartu agar bersih di Light Mode maupun Dark Mode.
- **Target Sentuh (Android):** Semua tombol, chip filter, dan ikon aksi wajib memiliki minimal area sentuh **`48dp × 48dp`** dengan jarak antar-tombol minimal **`8dp`**.

---

## 3. Arsitektur Navigasi & Alur Pengguna (User Flow)

### 3.1. Peta Navigasi Utama Aplikasi

```mermaid
flowchart LR
    SPLASH["Splash (0,9s Brand Reveal)"] -->|Belum Pernah Lihat Welcome| WELCOME["WelcomeScreen (Living Gallery Marquee + Slogan)"]
    SPLASH -->|Sudah Pernah & Belum Login| LOGIN["LoginScreen (Email + Google & FB)"]
    WELCOME -->|Mulai / Masuk| LOGIN
    LOGIN <--> REG["RegisterScreen"]
    SPLASH -->|Sudah Login| SHELL["MainShellScreen (Bottom Nav 4 Tab)"]
    LOGIN -->|Sukses / OAuth Callback| SHELL

    subgraph TABS["4 Tab Utama"]
        T1["Tab 1: ExploreScreen (Anggota 2)"]
        T2["Tab 2: PublishScreen (Anggota 3)"]
        T3["Tab 3: Aktivitas — Koleksi Saya & Pesanan Masuk (Anggota 5)"]
        T4["Tab 4: ProfileScreen + Toggle Tema (Anggota 1)"]
    end

    SHELL --> T1
    SHELL --> T2
    SHELL --> T3
    SHELL --> T4

    T1 -->|Tap Karya| DETAIL["ArtworkDetailScreen (Anggota 4)"]
    DETAIL -->|Personal Rp 0| FREE_MODAL["Modal Sukses Klaim + Traktir QRIS + Rekomendasi"]
    DETAIL -->|Commercial / Exclusive| CHECKOUT["CheckoutQrisScreen (Anggota 4)"]
    T2 -->|Menu Karyaku| MYART["MyArtworksScreen (Anggota 3)"]
    T3 -->|Tap Koleksi Approved| CERT["LicenseCertificateScreen (Offline — Anggota 5)"]
    T4 -->|Atur QRIS| QRIS["QrisSetupScreen (Anggota 1)"]
    T4 -->|Tentang Rupaka| ABOUT["AboutScreen (Anggota 1)"]
```

### 3.2. User Flow Pembeli — Klaim Gratis vs Beli Berbayar

```mermaid
flowchart TD
    A["Buka ExploreScreen"] --> B{"Online?"}
    B -->|Ya| C["Muat Karya dari Supabase + Simpan Cache"]
    B -->|Tidak| D["Tampilkan OfflineBanner + Data Cache Terakhir"]
    C --> E["Cari / Filter Kategori, Lisensi, atau Kreator Terdekat (GPS)"]
    D --> E
    E --> F["Tap Kartu Karya -> ArtworkDetailScreen"]
    F --> G{"Jenis Lisensi?"}

    G -->|Personal Rp 0| H["Pratinjau Tanpa Watermark"]
    H --> I["Tap Klaim Gratis -> RPC claim_free_artwork"]
    I --> J["Notifikasi Lokal + Modal Kode Lisensi RPK-YYYY-XXXXXX"]
    J --> K["Opsional: Traktir Kreator (QRIS) / Lihat Karya Berbayar Kreator"]
    J --> L["Masuk Koleksi Saya -> Unduh File Asli (RLS) + Sertifikat Offline + Verified Review"]

    G -->|Commercial / Exclusive| M["Pratinjau Dilapisi WatermarkOverlay Diagonal"]
    M --> N{"Status Karya Active?"}
    N -->|Sold Out| O["Tombol Beli Nonaktif (Badge Sold Out)"]
    N -->|Active| P["Tap Beli Lisensi -> CheckoutQrisScreen"]
    P --> Q["Scan/Simpan QRIS Kreator + Unggah Bukti Transfer"]
    Q --> R["Order Dibuat (pending) + Notifikasi Lokal Pengingat"]
    R --> S["Menunggu Verifikasi Kreator"]
    S -->|Approved| L
    S -->|Rejected| T["Tampil Status Ditolak + Alasan dari Kreator"]
```

### 3.3. User Flow Kreator — Publish Karya & Verifikasi Pesanan

```mermaid
flowchart TD
    A["Buka Tab Publish (PublishScreen)"] --> B{"Ada Draf Lokal?"}
    B -->|Ya| C["Tampilkan DraftBanner: Pulihkan / Hapus"]
    B -->|Tidak| D["Isi Form Baru"]
    C --> D
    D --> E["Pilih Pratinjau (image_picker) + File Asli PNG/JPG/PDF/ZIP (file_picker)"]
    E --> F["Pilih Lisensi (Personal / Komersial / Eksklusif) + Harga + Deteksi GPS"]
    F --> G["Auto-Save Draf ke shared_preferences"]
    G --> H["Submit -> Upload ke rupaka-media + Insert artworks & artwork_assets -> Hapus Draf"]
    H --> I["Kelola di MyArtworksScreen (Karyaku)"]

    J["Buka Tab Aktivitas -> Pesanan Masuk (IncomingOrdersScreen)"] --> K["Periksa Detail Order & Bukti Transfer QRIS"]
    K --> L{"Keputusan Kreator?"}
    L -->|Setujui| M["RPC approve_rupaka_order -> Terbit RPK-YYYY-XXXXXX"]
    M --> N{"Lisensi Eksklusif?"}
    N -->|Ya| O["Otomatis artworks.status = sold_out + Order Pending Lain Ditolak"]
    N -->|Tidak| P["Karya Tetap Active untuk Pembeli Berikutnya"]
    L -->|Tolak| Q["Dialog Isi Alasan Wajib (>= 5 karakter) -> RPC reject_rupaka_order"]
```

---

## 4. Spesifikasi Tata Letak 13 Layar Utama

| # | Layar | Pemilik | Fokus Tunggal & Komponen Kunci | Catatan Light/Dark & State Wajib |
|---|---|---|---|---|
| 0 | `WelcomeScreen` | Anggota 1 | Brief Splash `0,9s` → 1 layar penuh: **58% atas** berupa *Living Gallery Marquee* 2 baris berlawanan arah (gradasi pudar halus di tepi atas & bawah); **42% bawah** menampilkan logo **Rupaka**, slogan **"Karya nyata. Lisensi jelas."**, 1 kalimat penjelas, tombol *Mulai Sekarang* (`primary`), dan *Sudah punya akun? Masuk*. | Flag `rupaka_welcome_seen_v1` disimpan di `shared_preferences`; hormati `disableAnimationsOf(context)`. |
| 1 | `LoginScreen` | Anggota 1 | Header logo **Rupaka**, mode tab *Masuk/Daftar*, form email/password (dengan toggle visibilitas sandi), tombol *Masuk dengan Email* (`RupakaButton`), divider *"atau lanjutkan dengan"*, dan **2 tombol logo bulat sejajar (`52×52dp`, celah `14dp`) untuk Google & Facebook** (tanpa Apple). | Error validasi inline + spinner di dalam tombol/lingkaran OAuth (tidak memblokir seluruh layar). |
| 2 | `RegisterScreen` | Anggota 1 | Form `full_name`, `username`, `email`, `password` + konfirmasi, tombol *Buat Akun*, serta **2 tombol logo bulat Google & Facebook** untuk pendaftaran cepat. | Trigger DB `on_auth_user_created` otomatis membuat baris `profiles`; feedback error Bahasa Indonesia. |
| 3 | `ProfileScreen` | Anggota 1 | Header profil (avatar, nama, `@username`, kota), **Switch Dark Mode**, kartu status QRIS (*Terpasang* / *Belum Diatur*) → `QrisSetupScreen`, pintasan *Karyaku*, *Tentang Rupaka*, *Keluar*. | Toggle tema langsung memanggil `ThemeProvider.toggleTheme()` tanpa restart app. |
| 4 | `QrisSetupScreen` | Anggota 1 | Pratinjau gambar QRIS (latar putih khusus area QR agar selalu terbaca scanner walau Dark Mode!), tombol pilih dari Galeri/Kamera, tombol *Simpan QRIS*. | **Penting:** container gambar QRIS wajib memakai latar putih `#FFFFFF` + padding `12dp` di Light maupun Dark Mode agar kode QR mudah dipindai! |
| 5 | `AboutScreen` | Anggota 1 | Deskripsi Rupaka, versi aplikasi, institusi (*UAS Pemrograman Mobile — Undiksha*), daftar 5 anggota tim + NIM + peran. | Tampil rapi dengan divider 1px, tanpa kartu bertumpuk. |
| 6 | `ExploreScreen` | Anggota 2 | `OfflineBanner` (jika offline), kolom cari, baris chip kategori + dropdown/chip lisensi + chip *Kreator Terdekat (GPS)*, grid 2 kolom `ArtworkCard`. | Skeleton/shimmer loading, empty state dengan tombol *Reset Filter*, error state dengan *Coba Lagi*. |
| 7 | `PublishScreen` | Anggota 3 | `DraftBanner` (jika ada draf), picker Pratinjau (`image_picker`), picker File Asli (`file_picker` + tampil nama & ukuran file), input judul/deskripsi/kategori, `LicenseSelector` 3 kartu radio, field harga (terkunci Rp 0 saat Personal), tombol *Deteksi Lokasi GPS*, tombol *Publikasikan* + akses *Karyaku* di AppBar. | Peringatan ramah jika memilih berbayar tetapi QRIS profil belum diisi. |
| 8 | `MyArtworksScreen` | Anggota 3 | Daftar karya milik sendiri dengan badge status (`Active` / `Sold Out` / `Archived`), menu *Edit* dan *Arsipkan/Aktifkan*. | Empty state dengan tombol *Unggah Karya Pertama*. |
| 9 | `ArtworkDetailScreen` | Anggota 4 | Gambar pratinjau penuh + `WatermarkOverlay` diagonal (khusus berbayar belum dimiliki), judul, harga (`monoCode`), info kreator + kota, `LicenseSummaryCard`, daftar *Verified Review*, sticky bottom bar aksi (*Klaim Gratis* / *Beli Lisensi* / *Sudah Dimiliki — Buka Koleksi* / *Sold Out*). | Modal sukses klaim gratis menampilkan Kode Lisensi, tombol *Traktir Kreator (QRIS)* (`TraktirQrisSheet`), dan carousel horizontal rekomendasi karya berbayar kreator. |
| 10 | `CheckoutQrisScreen` | Anggota 4 | Ringkasan karya & nominal (`monoCode`), gambar QRIS kreator dalam bingkai putih `#FFFFFF`, area unggah bukti transfer (`image_picker`), tombol *Kirim Bukti Pembayaran*. | Disabled saat sedang upload; tampil konfirmasi & notifikasi lokal setelah sukses. |
| 11 | `IncomingOrdersScreen` & `CollectionScreen` (Tab Aktivitas) | Anggota 5 | Segmented TabBar atas: **Koleksi Saya** (daftar karya `approved`, tombol *Sertifikat* & *Unduh File Asli* + form *Verified Review*) dan **Pesanan Masuk** (filter status, pratinjau bukti bayar zoomable, tombol *Setujui* & *Tolak* dengan dialog alasan wajib). | **Koleksi Saya** tetap terbuka saat offline (menampilkan `OfflineBanner` + tombol *Buka Sertifikat Offline*). |
| 12 | `LicenseCertificateScreen` | Anggota 5 | Kartu sertifikat bergaya editorial (border ganda tipis, logo Rupaka, lencana *Terverifikasi*, **Kode Lisensi `RPK-YYYY-XXXXXX`** besar dalam `JetBrains Mono` + tombol salin, judul karya, jenis lisensi, nama kreator, nama pembeli, tanggal verifikasi). | 100% dapat dibuka offline dari `shared_preferences`; kontras tinggi di Light & Dark Mode. |

---

## 5. Sistem Animasi, Loading, Pop-up & Shared Feedback Kit

Agar seluruh 13 layar terasa seragam kelas studio (desainer & editor), **Anggota 1 (`T03`)** menyediakan helper terpusat di `lib/core/widgets/` dan **Anggota 2–5 wajib memanggilnya** (dilarang membuat `CircularProgressIndicator` polos di tengah layar atau `AlertDialog` kaku sendiri-sendiri).

### 5.1. Kontrak Kurva & Durasi Animasi

| Pola Interaksi | Durasi & Kurva | Implementasi Flutter |
|---|---|---|
| **Shimmer Skeleton Loading** | `1250ms` `Curves.linear` | `RupakaShimmer` (`ExploreGridSkeleton`, `DetailSkeleton`, `OrderListSkeleton`) |
| **Card Staggered Reveal** | `360ms` `Curves.easeOutExpo` + `35–45ms`/kartu | `TweenAnimationBuilder` pada `ArtworkCard` |
| **Button Press & Inline Loading** | `140ms` scale `0.97` + `HapticFeedback.lightImpact()` | `RupakaButton` (`minHeight: 48`, spinner internal saat `isLoading: true`) |
| **Explore → Detail Transition** | `320ms` `Curves.easeOutExpo` | `Hero(tag: 'artwork-${art.id}')` pada gambar pratinjau |
| **Modal Bottom Sheet** | `320ms` `Curves.easeOutExpo` | `showRupakaSheet` (radius atas `20dp`, drag-handle tengah) |
| **Confirmation Dialog** | `240ms` `Curves.easeOutBack` (pop halus) | `showRupakaDialog` (khusus aksi kritis/destruktif) |
| **Floating Toast / SnackBar** | `260ms` `Curves.easeOutExpo` | `showRupakaSnackBar` (`SnackBarBehavior.floating`, radius `10dp`, indikator warna semantik) |
| **Full-Screen Lightbox Zoom** | `220ms` fade + pinch-to-zoom | `showRupakaImageLightbox` (`InteractiveViewer`, tetap ber-watermark untuk karya berbayar) |
| **Upload Progress 3 Tahap** | `360ms` `Curves.easeOutExpo` | `LinearProgressIndicator` + label langkah (*Pratinjau → File Asli → Simpan Katalog*) di `PublishScreen` |
| **Collapsible Offline Banner** | `260ms` `Curves.easeOutExpo` | `AnimatedSize` + `AnimatedOpacity` pada `OfflineBanner` |

> **Aksesibilitas Gerak:** Cek `MediaQuery.disableAnimationsOf(context)` — jika aktif, matikan stagger & marquee agar ramah pengguna sensitif gerak.

### 5.2. Hierarki 4 Jenis Pop-up / Overlay (Jangan Salah Pilih!)
1. **Modal Bottom Sheet (`showRupakaSheet`):** Untuk konten kontekstual kaya interaksi — Modal Sukses Klaim Gratis (Kode `RPK-YYYY-XXXXXX` + tombol salin `Salin → Disalin` + tombol *Traktir Kreator QRIS* + rekomendasi berbayar), `TraktirQrisSheet`, pilihan sumber Kamera/Galeri, dan form *Verified Review*.
2. **Confirmation Dialog (`showRupakaDialog`):** **Hanya** untuk aksi kritis/berisiko — Konfirmasi *Setujui Pesanan Eksklusif* (peringatan otomatis `Sold Out`), Dialog *Tolak Pesanan* (wajib alasan ≥ 5 karakter), *Arsipkan Karya*, dan *Logout*.
3. **Floating Toast (`showRupakaSnackBar`):** Umpan balik singkat non-blokir (*"Kode disalin"*, *"Draf tersimpan"*, *"QRIS diperbarui"*).
4. **Full-Screen Lightbox (`showRupakaImageLightbox`):** Zoom pratinjau karya di Detail dan zoom bukti transfer QRIS di *Pesanan Masuk*.

---

## 6. Checklist Anti-Slop Sebelum PR (Wajib Lulus di Setiap Layar)

- [ ] Tidak ada warna hex hardcode di `lib/features/**` — semua lewat `Theme.of(context)` / `AppColors`.
- [ ] Sudah diuji di **Light Mode** dan **Dark Mode** (termasuk bingkai QRIS tetap putih `#FFFFFF`).
- [ ] Menggunakan **Shared UI & Motion Kit** (`RupakaShimmer`, `RupakaButton`, `showRupakaSheet`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox`) — tanpa spinner polos di layar kosong.
- [ ] Tidak ada gradien ungu-biru generik, tidak ada *nested cards* (`Card` di dalam `Card`), tidak ada emoji sebagai ikon UI.
- [ ] Tidak ada angka/metrik palsu (*dummy counters*).
- [ ] Semua 4 state ditangani: `Loading` (Shimmer), `Empty` (dengan CTA), `Error` (dengan *Coba Lagi*), dan `OfflineBanner` (pada Explore & Koleksi/Sertifikat).
- [ ] Semua tombol/chip memiliki area sentuh minimal `48dp` (tombol OAuth bulat `52×52dp`) dan jarak antar-elemen minimal `8dp`.
