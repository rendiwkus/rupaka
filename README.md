# Rupaka (`project_uas_pemrograman_mobile`)

**UAS Pemrograman Mobile — Universitas Pendidikan Ganesha (Undiksha)**

**Rupaka** adalah aplikasi mobile berbasis **Flutter** dan **Supabase** sebagai ruang etalase dan *marketplace* karya digital kreatif (ilustrasi, *template* desain, fotografi, *preset*, dan *e-book*) dengan tiga tingkat lisensi (`Personal`, `Komersial`, `Eksklusif`), Kode Lisensi (`RPK-YYYY-XXXXXX`), pratinjau ber-*watermark* diagonal, verifikasi QRIS, perlindungan file asli berbasis *Row Level Security* (RLS), serta dukungan **Light Mode & Dark Mode**.

---

## Tim Pengembang (5 Anggota)

| Anggota | Nama Lengkap | NIM | Modul Tanggung Jawab | Task |
|---|---|---|---|---|
| **Anggota 1 (Ketua)** | **Rendi Wija Kusuma** | `2415051045` | Fondasi, Auth, Navigasi, Profil QRIS, Theme Light/Dark, About Tim & Rilis APK | `T01`–`T05` |
| **Anggota 2** | **I Kadek Brilianta Prawira Arta** | `2415052013` | Galeri Explore, Pencarian, Filter Kategori/Lisensi, GPS Terdekat & Cache Offline | `T06`–`T10` |
| **Anggota 3** | **Ni Komang Tri Lindyasari** | `2415051017` | Form Publish, Upload Pratinjau & File Asli (`PNG/JPG/PDF/ZIP`), GPS, Draf Lokal & Karyaku | `T11`–`T15` |
| **Anggota 4** | **Gena Anggarani** | `2415051038` | Detail Karya Watermark, Ringkasan Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal | `T16`–`T20` |
| **Anggota 5** | **I Ketut Alit Junaedi Wardana** | `2415051050` | Pesanan Masuk (Verifikasi + Auto `sold_out`), Koleksi Saya (RLS), Sertifikat Offline & Verified Review | `T21`–`T25` |

---

## Dokumentasi Lengkap Proyek (Sumber Kebenaran Vibe Coding)

Baca dokumen berikut sebelum memulai coding atau memberi instruksi ke AI Agent:

1. [AGENTS.md](AGENTS.md) — Aturan arsitektur `Screen → Provider → Repository`, batas folder 5 anggota, standar anti-slop, dan 4 skill aktif di `.agents/skills/`
2. [docs/PRD.md](docs/PRD.md) — **Product Requirements Document**: spesifikasi produk, aturan bisnis 3 lisensi, fitur mobile, dan kriteria penerimaan
3. [docs/SRS.md](docs/SRS.md) — **Software Requirements Specification**: kebutuhan fungsional (`FR-01`–`FR-25`), non-fungsional (`NFR-01`–`NFR-08`), izin Android 13+/14+, dan matriks edge case
4. [docs/SDD.md](docs/SDD.md) — **System Design Document**: arsitektur berlapis, ERD & SQL 5 tabel Supabase, RLS, RPC atomik, Storage `rupaka-media`, kontrak Provider/Repository, dan skema cache lokal *(ringkasan cepat di [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md))*
5. [docs/UI_UX_FLOW.md](docs/UI_UX_FLOW.md) — **UI/UX Flow & Design System**: token Light & Dark Mode WCAG AA, tipografi, user flow Kreator & Pembeli, spesifikasi 12 layar, dan checklist anti-slop
6. [docs/TASKS.md](docs/TASKS.md) — **Task Breakdown (`T01`–`T25`)**: jadwal sprint menuju 19 Desember 2026, dependensi antar-task, dan template prompt Vibe Coding siap pakai per anggota
7. `docs/ai-log/` — Log kolaborasi AI (Alur 11b) per anggota (`anggota-1.md` s.d. `anggota-5.md`)

---

## Prasyarat (Prerequisites)

- **Flutter SDK** (channel `stable`, Dart SDK `^3.14.0`)
- **Git**
- **Android Studio** atau **VS Code** (ekstensi Flutter & Dart)

---

## Cara Menjalankan Project (Untuk Kolaborator)

1. **Clone repository:**
   ```bash
   git clone https://github.com/rendiwkus/rupaka.git
   cd rupaka
   ```

2. **Siapkan kredensial Supabase lokal (`env.json`):**
   Salin `env.example.json` menjadi `env.json`, lalu isi `SUPABASE_URL` dan `SUPABASE_ANON_KEY` dari proyek Supabase tim.
   > **Penting:** Jangan pernah commit `env.json` (sudah diabaikan di `.gitignore`).

3. **Install dependencies:**
   ```bash
   flutter pub get
   ```

4. **Jalankan aplikasi:**
   ```bash
   flutter run --dart-define-from-file=env.json
   ```

5. **Cek analisis kode & test sebelum commit:**
   ```bash
   flutter analyze
   flutter test
   ```

---

## Alur Kerja Kolaborasi Git (Branching & Pull Request)

1. Tarik update terbaru dari `main`:
   ```bash
   git checkout main
   git pull origin main
   ```
2. Buat branch sesuai ID task di `docs/TASKS.md`:
   ```bash
   git checkout -b feat/T07-explore-grid
   ```
3. Commit perubahan & push branch:
   ```bash
   git add .
   git commit -m "feat(explore): implementasi grid galeri karya (T07)"
   git push -u origin feat/T07-explore-grid
   ```
4. Buat **Pull Request** ke `main` di GitHub dan pastikan pengecekan CI (`flutter analyze` & `flutter test`) lulus.

---

## Penting: Cara Mengambil Update dari Anggota Lain (Sinkronisasi Git)

Saat ada anggota tim yang melakukan `git push` atau merge ke GitHub, **file di VS Code / Antigravity IDE lokal kamu tidak akan berubah secara otomatis**. Kamu perlu menarik (*pull*) perubahan terbaru secara manual agar pekerjaan lokal tidak tertimpa mendadak.

1. **Lewat Terminal:**
   - Jika sedang di branch `main` atau sedang berada di branch fitur (`feat/TXX-...`) dan ingin mengambil update terbaru dari `main`:
     ```bash
     git pull origin main
     ```
2. **Lewat UI VS Code / Antigravity IDE:**
   - Buka panel **Source Control** (`Ctrl+Shift+G`) → klik **`...` → Pull** (atau tombol **Sync Changes**).
3. **Tips — Aktifkan Notifikasi Update (`Auto Fetch`):**
   - Buka **Settings** (`Ctrl+,`) → cari `git.autofetch` → ubah ke **`all`** (atau **`true`**).
   - IDE akan otomatis mengecek update di GitHub dan menampilkan indikator panah bawah (misal `↓ 2`) di pojok kiri bawah tanpa menimpa file lokal, sehingga kamu tahu kapan harus klik **Pull / Sync**.

> **Kebiasaan wajib tim:** selalu jalankan `git pull origin main` setiap kali baru mulai ngoding dan sebelum membuka Pull Request.
