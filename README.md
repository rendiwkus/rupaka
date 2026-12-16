# project_uas_pemrograman_mobile

Project UAS Pemrograman Mobile dengan tema **Industri Creative Collaboration**.

---

## Prasyarat (Prerequisites)

Pastikan di komputer masing-masing sudah terpasang:
- **Flutter SDK** (channel `stable`, Dart SDK `^3.14.0` / Flutter `3.50.x` atau lebih baru)
- **Git**
- **Android Studio** atau **VS Code** (dengan ekstensi Flutter & Dart)

---

## Cara Menjalankan Project (Untuk Kolaborator)

1. **Clone repository:**
   ```bash
   git clone https://github.com/rendiwkus/project_uas_pemrograman-mobile.git
   cd project_uas_pemrograman-mobile
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Cek perangkat/emulator yang tersedia:**
   ```bash
   flutter devices
   ```

4. **Jalankan aplikasi:**
   ```bash
   flutter run
   ```

5. **Jalankan pengecekan kode & unit test sebelum commit:**
   ```bash
   flutter analyze
   flutter test
   ```

---

## Alur Kerja Kolaborasi Git (Branching & Pull Request)

Agar tidak terjadi konflik saat bekerja bersama, hindari push langsung ke branch `main`. Gunakan alur berikut:

1. **Selalu tarik update terbaru dari `main` sebelum mulai mengerjakan fitur:**
   ```bash
   git checkout main
   git pull origin main
   ```

2. **Buat branch baru untuk fitur atau perbaikan yang dikerjakan:**
   ```bash
   git checkout -b feat/nama-fitur
   # contoh: feat/login-screen, fix/navbar-layout, ui/home-page
   ```

3. **Commit perubahan dengan pesan yang jelas:**
   ```bash
   git add .
   git commit -m "feat: tambah halaman login"
   ```

4. **Push branch ke GitHub:**
   ```bash
   git push -u origin feat/nama-fitur
   ```

5. **Buat Pull Request (PR) di GitHub** dari branch fitur ke `main`, lalu minta review dari anggota tim sebelum di-merge.

---

## Struktur Folder Utama

- `lib/` — Kode utama aplikasi Flutter (`main.dart`, halaman, widget, model, service)
- `test/` — Unit test dan widget test
- `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` — Konfigurasi platform

> **Catatan:** File lokal seperti `android/local.properties`, `.env`, `.dart_tool/`, dan `build/` sudah masuk `.gitignore` agar tidak bentrok antar perangkat kolaborator.
