# AGENTS.md — Panduan AI Agent & Tim Rupaka

Dokumen ini adalah kontrak kerja wajib bagi seluruh anggota tim (5 orang) dan AI coding agent yang bekerja di repositori **Rupaka** (UAS Pemrograman Mobile — Universitas Pendidikan Ganesha / Undiksha, Alur 11b — Vibe Coding Terstruktur).

## 1. Sumber Kebenaran (Baca Sebelum Menulis Kode)
1. `docs/PRD.md` — Spesifikasi produk, ruang lingkup, aturan bisnis 3 lisensi, dan kriteria penerimaan.
2. `docs/SRS.md` — Spesifikasi kebutuhan fungsional (`FR-01`–`FR-25`), non-fungsional (`NFR-01`–`NFR-08`), izin perangkat Android, dan matriks edge case.
3. `docs/SDD.md` — Desain sistem lengkap: arsitektur berlapis, ERD 5 tabel PostgreSQL, kebijakan RLS, fungsi RPC atomik, struktur Storage `rupaka-media`, kontrak kelas, dan skema cache lokal. *(Ringkasan cepat juga tersedia di `docs/ARCHITECTURE.md`.)*
4. `docs/UI_UX_FLOW.md` — Sistem desain Light + Dark Mode, token warna WCAG AA, tipografi, alur layar (user flow), layout 12 layar, dan checklist anti-slop.
5. `docs/TASKS.md` — Task Breakdown 25 task (`T01`–`T25`), jadwal menuju 19 Desember 2026, dependensi, dan template prompt Vibe Coding per anggota.
6. `docs/ai-log/anggota-<1..5>.md` — Log prompt, keputusan teknis, dan verifikasi per anggota.

## 2. Daftar Anggota Tim & Batas Kepemilikan Folder (Anti Konflik Git)

Setiap anggota **hanya** mengedit folder miliknya sendiri kecuali ada kesepakatan PR bersama:

| Anggota | Nama Lengkap | NIM | Branch Tetap | Folder Kepemilikan | Task |
|---|---|---|---|---|---|
| **Anggota 1 (Ketua)** | **Rendi Wija Kusuma** | `2415051045` | `anggota-1-rendi` | `lib/core/`, `lib/models/`, `lib/features/auth_profile/`, `supabase/`, `lib/main.dart`, `pubspec.yaml` | `T01`–`T05` |
| **Anggota 2** | **I Kadek Brilianta Prawira Arta** | `2415052013` | `anggota-2-brilianta` | `lib/features/explore/` | `T06`–`T10` |
| **Anggota 3** | **Ni Komang Tri Lindyasari** | `2415051017` | `anggota-3-tri` | `lib/features/publish/` | `T11`–`T15` |
| **Anggota 4** | **Gena Anggarani** | `2415051038` | `anggota-4-gena` | `lib/features/detail_checkout/` | `T16`–`T20` |
| **Anggota 5** | **I Ketut Alit Junaedi Wardana** | `2415051050` | `anggota-5-alit` | `lib/features/orders_collection/` | `T21`–`T25` |

> **Protokol Wajib AI Agent Sebelum Menulis 1 Baris Kode:**
> 1. Verifikasi branch aktif (`git branch --show-current`) — wajib berada di branch anggota sendiri (bukan `main`).
> 2. **Baca langsung file aktual yang sudah ada** di `lib/models/`, `lib/core/theme/app_colors.dart`, `lib/core/services/`, `lib/core/widgets/`, dan `lib/core/router/app_router.dart` sebelum membuat kode baru agar **tidak mengarang nama class, field, atau method**.
> 3. **Dilarang mengedit file di luar folder kepemilikan anggota** (kecuali `docs/ai-log/anggota-<n>.md` dan file test baru di `test/`). Jika butuh pendaftaran route/tab di `MainShellScreen` atau `AppRouter`, catat di akhir jawaban agar Ketua (Rendi) mengintegrasikannya dengan rapi saat merge.

## 3. Aturan Arsitektur Wajib (Non-Negotiable)
- **Pola Berlapis Seragam:** `Screen → Provider (ChangeNotifier) → Repository`.
- **Dilarang keras** memanggil `Supabase.instance.client` langsung dari `Screen` atau `Widget`. Semua akses Supabase (Auth, PostgREST, RPC, Storage) hanya boleh berada di `data/*_repository.dart`.
- **Operasi Kritis via RPC Atomik:**
  - Klaim gratis (`personal`) wajib memanggil RPC `claim_free_artwork(p_artwork_id)` (pembeli dilarang insert langsung `orders.status = 'approved'`).
  - Persetujuan pesanan oleh kreator wajib memanggil RPC `approve_rupaka_order(p_order_id)` agar penerbitan `RPK-YYYY-XXXXXX` dan perubahan `artworks.status = 'sold_out'` (khusus `exclusive`) berjalan atomik tanpa *race condition*.
  - Penolakan pesanan wajib memanggil RPC `reject_rupaka_order(p_order_id, p_reason)` dengan validasi alasan minimal 5 karakter.
- **State Management:** Gunakan package `provider` (`ChangeNotifier`) termasuk `ThemeProvider` untuk Light/Dark Mode. Jangan menambah Bloc/Riverpod/GetX.
- **Kredensial Aman:** Semua kredensial Supabase wajib dibaca lewat `String.fromEnvironment` dengan `--dart-define-from-file=env.json`. Jangan pernah hardcode URL/key dan jangan pernah commit `env.json`.
- **Prinsip Ponytail:** Tulis kode seminimal mungkin yang langsung menyelesaikan task. Jangan membuat abstraksi, factory, atau layer tambahan di luar `docs/SDD.md`.

## 4. Standar UI Anti-Slop (Light + Dark Mode Konsisten Lintas Modul)
- Semua warna dan tipografi wajib diambil melalui `Theme.of(context)` / `context.rupakaColors` yang bersumber dari `lib/core/theme/app_colors.dart` dan `lib/core/theme/app_theme.dart` (mendukung Light Mode **Botanical Cream** `#FFF6C0` + `#2F6B3F` / `#7FB77E` & Dark Mode **Deep Forest Night** `#111813` + `#7FB77E` / `#2F6B3F`). Dilarang hardcode warna hex di widget fitur.
- **Dilarang:** gradien ungu-biru default AI, kartu di dalam kartu (*nested cards*), emoji sebagai pengganti ikon, serta angka/statistik palsu (dummy metrics).
- Gunakan **Material Icons**, border tipis `1px`, touch target minimal `48dp` (`minHeight: 48`), dan hierarki tipografi (`Space Grotesk` heading, `Archivo` body, `JetBrains Mono` untuk kode lisensi & harga).
- Pastikan seluruh state tampil dengan benar: `loading`, `empty`, `error` (dengan tombol *Coba Lagi*), dan `offline` (pada layar Explore & Koleksi/Sertifikat).

## 5. Skill Code Aktif di `.agents/skills/`
1. `ui-ux-pro-max` — Referensi sistem desain UI/UX, warna, tipografi, dan praktik terbaik Flutter.
2. `design-taste-frontend` — Prinsip desain terarah dan konsisten (anti-template).
3. `hallmark` — Standar UI "made, not generated" (token ketat, anti-slop visual, satu fokus per layar).
4. `ponytail` — Disiplin pragmatic engineering (YAGNI, hindari over-engineering dan boilerplate).

## 6. Definisi Selesai (Definition of Done) Per Task
1. Kode berada di folder modul yang tepat dan mengikuti `Screen → Provider → Repository`.
2. Mendukung Light Mode & Dark Mode tanpa warna hardcode (memakai `context.rupakaColors` / `Theme.of(context)`) serta memakai Shared UI & Motion Kit di `lib/core/widgets/`.
3. `flutter analyze` menghasilkan **0 error** dan **0 warning** baru, dan `flutter test` lulus.
4. Minimal 1 unit/widget test atau verifikasi manual tercatat di `docs/ai-log/anggota-<n>.md`.
5. Dikerjakan di branch tetap anggota masing-masing (`anggota-1-rendi` s.d. `anggota-5-alit`) dan di-merge ke `main` lewat Pull Request.
