# Rupaka (`project_uas_pemrograman_mobile`)

**UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)**

**Rupaka** adalah aplikasi mobile berbasis **Flutter** dan **Supabase** sebagai ruang etalase dan *marketplace* karya digital kreatif (ilustrasi, *template* desain, fotografi, *preset*, dan *e-book*) dengan tiga tingkat lisensi (`Personal`, `Komersial`, `Eksklusif`), Kode Lisensi (`RPK-YYYY-XXXXXX`), pratinjau ber-*watermark* diagonal, verifikasi QRIS, perlindungan file asli berbasis *Row Level Security* (RLS), serta dukungan **Light Mode & Dark Mode**.

---

## 1. Tim Pengembang & Pembagian Modul (5 Anggota)

> **Aturan emas agar tidak bentrok (konflik kode):** Setiap anggota **hanya mengedit folder miliknya sendiri** sesuai tabel di bawah ini.

| Anggota | Nama Lengkap | NIM | Modul Tanggung Jawab | Folder Kepemilikan | Task |
|---|---|---|---|---|---|
| **Anggota 1 (Ketua)** | **Rendi Wija Kusuma** | `2415051045` | Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About Tim & Rilis APK | `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml` | `T01`–`T05` |
| **Anggota 2** | **Kadek Brilianta Prawira Arta** | `2415052013` | Galeri Explore, Pencarian, Filter Kategori/Lisensi, GPS Terdekat & Cache Offline | `lib/features/explore/` | `T06`–`T10` |
| **Anggota 3** | **Ni Komang Tri Lindyasari** | `2415051017` | Form Publish, Upload Pratinjau & File Asli (`PNG/JPG/PDF/ZIP`), GPS, Draf Lokal & Karyaku | `lib/features/publish/` | `T11`–`T15` |
| **Anggota 4** | **Gena Anggarani** | `2415051038` | Detail Karya Watermark, Ringkasan Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal | `lib/features/detail_checkout/` | `T16`–`T20` |
| **Anggota 5** | **I Ketut Alit Junaedi Wardana** | `2415051050` | Pesanan Masuk (Verifikasi + Auto `sold_out`), Koleksi Saya (RLS), Sertifikat Offline & Verified Review | `lib/features/orders_collection/` | `T21`–`T25` |

---

## 2. Setup Awal untuk Pemula (Cukup Dilakukan 1 Kali)

Pastikan di laptop kamu sudah terpasang **Flutter SDK** (`stable`, Dart `^3.14.0`), **Git**, dan **VS Code / Antigravity IDE / Android Studio**.

### Langkah 1 — Clone Repository dari GitHub
Buka terminal (PowerShell / Git Bash / Terminal di VS Code), pilih folder tempat menyimpan project, lalu jalankan:
```bash
git clone https://github.com/rendiwkus/rupaka.git
cd rupaka
```

### Langkah 2 — WAJIB: Buat File `env.json` (Agar Tidak Error Saat `flutter run`)
File `env.json` berisi kunci rahasia Supabase, sehingga **sengaja tidak di-upload ke GitHub** (masuk `.gitignore`). Karena itu, setiap anggota wajib menyalinnya dari `env.example.json` di laptop masing-masing:

- **Jika pakai PowerShell (Windows):**
  ```powershell
  Copy-Item env.example.json env.json
  ```
- **Jika pakai Git Bash / macOS / Linux:**
  ```bash
  cp env.example.json env.json
  ```
- **Atau cara manual di VS Code:** Klik kanan file `env.example.json` → **Copy** → **Paste** → ubah namanya menjadi `env.json`.

Setelah itu, buka `env.json` lalu isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` yang dibagikan Ketua (Rendi) di grup tim.
> **PENTING:** Jangan pernah menghapus `env.json` dari `.gitignore` dan jangan pernah commit `env.json` ke GitHub!

### Langkah 3 — Download Semua Package Flutter
```bash
flutter pub get
```

### Langkah 4 — Hubungkan HP Android atau Nyalakan Emulator
Aplikasi Rupaka menggunakan **Kamera/Galeri, GPS, dan Notifikasi Lokal Android**, jadi sebaiknya dijalankan di HP Android atau Emulator Android (bukan Chrome/Windows):
- **Opsi A — HP Android fisik (paling ringan & disarankan):**
  1. Di HP Android: buka **Pengaturan → Tentang Ponsel** → ketuk **Nomor Bentukan (Build Number)** 7 kali sampai muncul *"Anda sekarang pengembang"*.
  2. Buka **Pengaturan → Opsi Pengembang (Developer Options)** → aktifkan **USB Debugging**.
  3. Colok HP ke laptop dengan kabel data → jika muncul popup di HP, klik **Izinkan / Allow**.
- **Opsi B — Emulator Android Studio:**
  Buka Android Studio → **Device Manager** → klik tombol **Play (▶)** pada emulator, tunggu sampai masuk layar utama Android.

Cek apakah HP/Emulator sudah terdeteksi:
```bash
flutter devices
```

### Langkah 5 — Jalankan Aplikasi
```bash
flutter run --dart-define-from-file=env.json
```
Jika ada lebih dari 1 perangkat yang muncul, kamu bisa langsung menyebutkan ID perangkatnya agar tidak ditanya terus, misalnya:
```bash
flutter run -d <device_id> --dart-define-from-file=env.json
```

---

## 3. Panduan Kolaborasi GitHub dari Nol (Untuk Pemula)

Kalau baru pertama kali pakai GitHub bareng tim, cukup pahami **3 istilah** ini:
- **`main`** = cabang utama berisi kode resmi milik tim. **Jangan langsung mengedit/push di `main`!**
- **`branch`** (misal `feat/T07-explore-grid`) = ruang kerja pribadi kamu agar pekerjaanmu tidak mengganggu teman lain.
- **`Pull Request (PR)`** = permintaan resmi di web GitHub untuk menggabungkan hasil kerjamu dari `branch` ke `main` setelah lolos cek otomatis.

### Alur Harian Setiap Kali Mau Mengerjakan Task

#### 1. Tarik Update Terbaru dari Teman (WAJIB Sebelum Mulai!)
> **Penting diketahui:** Saat teman lain `git push` atau merge ke GitHub, **file di VS Code / Antigravity IDE kamu TIDAK akan berubah otomatis**. Kamu wajib menjalankan `git pull` terlebih dahulu!

```bash
git checkout main
git pull origin main
```
*(Bisa juga lewat UI VS Code / Antigravity IDE: buka ikon **Source Control** `Ctrl+Shift+G` → klik **`...` → Pull** atau tombol **Sync Changes**.)*

**Tips Auto-Notifikasi Update di IDE:**
Buka **Settings** (`Ctrl+,`) → cari `git.autofetch` → ubah ke **`all`**. Nanti jika ada teman yang baru push ke GitHub, pojok kiri bawah IDE akan memunculkan tanda panah bawah (misal `↓ 2`) supaya kamu tahu ada update baru.

#### 2. Buat Branch Baru Sesuai ID Task di `docs/TASKS.md`
Contoh untuk Anggota 2 yang mau mengerjakan `T07`:
```bash
git checkout -b feat/T07-explore-grid
```
Cek apakah kamu sudah berada di branch baru (bukan `main`):
```bash
git branch
```
*(Tanda bintang `*` harus ada di depan `feat/T07-explore-grid`.)*

#### 3. Kerjakan Kode (Atau Vibe Coding dengan AI Agent)
- Edit hanya file di folder kepemilikan kamu.
- Kamu bisa langsung menyalin **Template Prompt Vibe Coding** di [docs/TASKS.md](docs/TASKS.md) untuk diberikan ke AI Agent.
- Jangan lupa catat ringkasan pengerjaan di `docs/ai-log/anggota-<nomor>.md`.

#### 4. Cek Kode Bebas Error Sebelum Push
```bash
flutter analyze
flutter test
```
Pastikan tidak ada tulisan `error`.

#### 5. Commit & Push Branch Kamu ke GitHub
Cek dulu file apa saja yang berubah (pastikan `env.json` **tidak** muncul):
```bash
git status
```
Lalu simpan dan kirim ke GitHub:
```bash
git add .
git commit -m "feat(explore): implementasi grid galeri karya (T07)"
git push -u origin feat/T07-explore-grid
```

#### 6. Buat Pull Request (PR) di Web GitHub
1. Buka `https://github.com/rendiwkus/rupaka` di browser.
2. Biasanya muncul kotak kuning/hijau di atas bertuliskan **"Compare & pull request"** → klik tombol tersebut.
3. Pastikan arah merge di bagian atas adalah: **`base: main` ← `compare: feat/T07-explore-grid`**.
4. Isi judul & checklist PR singkat → klik **Create pull request**.
5. Tunggu sekitar 1–2 menit sampai cek otomatis **Analyze & Test** berwarna **hijau (✓)**.
6. Setelah dicek/disetujui tim, klik **Merge pull request** → **Confirm merge**.
7. Kembali ke VS Code / terminal lokal, pindah balik ke `main` dan tarik hasil merge:
   ```bash
   git checkout main
   git pull origin main
   ```

---

## 4. Troubleshooting — Error yang Sering Muncul & Solusinya

### Error 1: `Did not find the file passed to "--dart-define-from-file". Path: env.json`
- **Penyebab:** Kamu belum membuat file `env.json` di folder root project (karena file ini memang tidak ikut di-upload ke GitHub demi keamanan).
- **Solusi:**
  1. Jalankan di PowerShell:
     ```powershell
     Copy-Item env.example.json env.json
     ```
     *(Atau salin `env.example.json` secara manual lalu ganti nama jadi `env.json`.)*
  2. Isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` di dalam `env.json` sesuai data dari Ketua (Rendi).
  3. Jalankan ulang `flutter run --dart-define-from-file=env.json`.

### Error 2: Saat `flutter run`, perangkat yang muncul hanya `Windows`, `Chrome`, `Edge` (Android tidak muncul)
- **Penyebab:** Belum ada HP Android yang terhubung USB Debugging atau belum ada Emulator Android yang dinyalakan.
- **Solusi:**
  - Hubungkan HP Android (aktif USB Debugging) atau nyalakan Emulator di Android Studio, lalu verifikasi dengan `flutter devices` sampai perangkat Android muncul.
  - **Catatan:** Memilih `[2] Chrome` atau `[1] Windows` boleh saja untuk mengecek tampilan UI ringan sementara, tetapi fitur native Android (Notifikasi Lokal, GPS Android, File Picker/Kamera HP) **wajib diuji di HP/Emulator Android**.

### Error 3: Gagal `git push` — `Updates were rejected because the remote contains work that you do not have locally`
- **Penyebab:** Di GitHub ada commit baru dari teman yang belum kamu tarik ke laptop.
- **Solusi:** Tarik dulu update terbaru, baru push lagi:
  ```bash
  git pull origin main
  git push
  ```

### Error 4: Terjadi `Merge Conflict` (muncul tulisan `<<<<<<< HEAD`, `=======`, `>>>>>>>`)
- **Penyebab:** Dua orang tidak sengaja mengedit baris yang sama pada satu file.
- **Solusi:**
  1. Buka file yang berwarna merah/bertanda `C` di VS Code.
  2. Di atas blok konflik akan muncul tombol kecil: **Accept Current Change** (pakai punyamu), **Accept Incoming Change** (pakai punya teman), atau **Accept Both Changes** (gabungkan keduanya). Pilih yang benar.
  3. Simpan file (`Ctrl+S`), lalu selesaikan merge:
     ```bash
     git add .
     git commit -m "chore: selesaikan merge conflict"
     git push
     ```
  4. Jika ragu bagian mana yang dipakai, **jangan asal hapus** — koordinasikan dulu dengan Ketua (Rendi) di grup.

### Error 5: Gagal `git pull` — `Your local changes to the following files would be overwritten by merge`
- **Penyebab:** Kamu punya perubahan yang belum di-commit, sementara di GitHub file yang sama berubah.
- **Solusi:** Simpan sementara pekerjaanmu (*stash*), tarik update, lalu kembalikan lagi:
  ```bash
  git stash
  git pull origin main
  git stash pop
  ```

### Error 6: Lupa bikin branch baru, terlanjur ngoding di `main`!
- **Tenang, kode kamu tidak hilang!** Selama belum di-push ke `main`, cukup langsung buat branch baru sekarang — semua perubahanmu akan otomatis ikut pindah ke branch baru tersebut:
  ```bash
  git checkout -b feat/TXX-nama-fitur
  ```
  Setelah itu lanjut `git add .`, `git commit`, dan `git push -u origin feat/TXX-nama-fitur`.

### Error 7: `flutter : The term 'flutter' is not recognized`
- **Penyebab:** Lokasi folder `flutter\bin` belum terdaftar di **Environment Variables (PATH)** Windows.
- **Solusi:** Tambahkan path `...\flutter\bin` ke *System/User Environment Variables → Path*, lalu tutup dan buka ulang VS Code / Terminal.

---

## 5. Dokumentasi Lengkap Proyek (Sumber Kebenaran Vibe Coding)

Baca dokumen berikut sebelum memulai coding atau memberi instruksi ke AI Agent:

1. [AGENTS.md](AGENTS.md) — Aturan arsitektur `Screen → Provider → Repository`, batas folder 5 anggota, standar anti-slop, dan 4 skill aktif di `.agents/skills/`
2. [docs/PRD.md](docs/PRD.md) — **Product Requirements Document**: spesifikasi produk, aturan bisnis 3 lisensi, fitur mobile, dan kriteria penerimaan
3. [docs/SRS.md](docs/SRS.md) — **Software Requirements Specification**: kebutuhan fungsional (`FR-01`–`FR-25`), non-fungsional (`NFR-01`–`NFR-08`), izin Android 13+/14+, dan matriks edge case
4. [docs/SDD.md](docs/SDD.md) — **System Design Document**: arsitektur berlapis, ERD & SQL 5 tabel Supabase, RLS, 3 RPC atomik, Storage `rupaka-media`, kontrak Provider/Repository, dan skema cache lokal *(ringkasan cepat di [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md))*
5. [docs/UI_UX_FLOW.md](docs/UI_UX_FLOW.md) — **UI/UX Flow & Design System**: token Light & Dark Mode WCAG AA, tipografi, user flow Kreator & Pembeli, spesifikasi 12 layar, dan checklist anti-slop
6. [docs/TASKS.md](docs/TASKS.md) — **Task Breakdown (`T01`–`T25`)**: jadwal sprint menuju 19 Desember 2026, dependensi antar-task, dan ringkasan alur kerja
7. `docs/prompts/` — **Prompt Vibe Coding Siap Copy-Paste Per Anggota** (`prompt-anggota-1-rendi.md` s.d. `prompt-anggota-5-alit.md`, masing-masing berisi 5 prompt spesifik per task + prompt audit sebelum PR)
8. `docs/ai-log/` — Log kolaborasi AI (Alur 11b) per anggota (`anggota-1.md` s.d. `anggota-5.md`)
