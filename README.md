# Rupaka (`project_uas_pemrograman_mobile`)

**Rupaka** adalah aplikasi mobile berbasis **Flutter** dan **Supabase** sebagai ruang etalase dan *marketplace* karya digital kreatif (ilustrasi, *template* desain, fotografi, *preset*, dan *e-book*) dengan tiga tingkat lisensi (`Personal`, `Komersial`, `Eksklusif`), Kode Lisensi (`RPK-YYYY-XXXXXX`), pratinjau ber-*watermark*, verifikasi QRIS, dan perlindungan aset berbasis *Row Level Security* (RLS).

---

## Dokumentasi Utama (Baca Sebelum Mulai Ngoding / Vibe Coding)

- [AGENTS.md](AGENTS.md) — Aturan arsitektur `Screen → Provider → Repository`, batas folder 5 anggota, standar UI anti-slop, dan daftar skill di `.agents/skills/`
- [docs/PRD.md](docs/PRD.md) — Spesifikasi produk, aturan bisnis lisensi/transaksi, dan kriteria penerimaan
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — Skema 5 tabel PostgreSQL Supabase, kebijakan RLS, dan bucket `rupaka-media`
- [docs/TASKS.md](docs/TASKS.md) — Pembagian 25 task (`T01`–`T25`) untuk 5 anggota tim
- `docs/ai-log/` — Catatan sesi Vibe Coding (Alur 11b) per anggota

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
