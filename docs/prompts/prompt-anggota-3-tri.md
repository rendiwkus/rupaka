# Panduan Prompt Vibe Coding — Anggota 3

- **Nama:** Ni Komang Tri Lindyasari (`2415051017`)
- **Branch Tetap:** `anggota-3-tri`
- **Peran:** Form Publish, Upload Pratinjau (`image_picker`) & File Asli (`file_picker` PNG/JPG/PDF/ZIP), GPS, Draf Lokal & Karyaku
- **Folder Kepemilikan:** `lib/features/publish/`
- **Task:** `T11` – `T15` (`FR-11` – `FR-15`)
- **Log AI:** `docs/ai-log/anggota-3.md`

> **Langkah Pertama Sebelum Mulai (Wajib):**
> ```bash
> git fetch origin
> git checkout anggota-3-tri
> git pull origin main
> ```
> Fondasi `T01`–`T03` sudah ada di `main`! **Instruksi Wajib ke AI:** Selalu baca dulu file aktual di `lib/models/`, `lib/core/theme/app_colors.dart` (`context.rupakaColors`), `lib/core/services/media_picker_service.dart`, `lib/core/services/location_service.dart`, `lib/core/widgets/`, dan `lib/core/router/app_router.dart` sebelum menulis kode agar 100% cocok dengan kontrak proyek.

---

## Prompt T11 — Publish Repository & Provider (Upload Media + 2 Tabel)
**Pastikan di branch kamu:** `git checkout anggota-3-tri && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-11 & NFR-08), docs/SDD.md (Bagian 3 & 4), dan docs/TASKS.md.
Gunakan prinsip ponytail (minimal & bersih). Saya Anggota 3 (Ni Komang Tri Lindyasari - 2415051017).
Kerjakan task T11 (FR-11) HANYA di folder lib/features/publish/ dengan pola Screen -> Provider -> Repository.

Yang wajib dibuat di T11:
1. lib/features/publish/data/publish_repository.dart:
   - Validasi sebelum upload: pratinjau wajib JPG/PNG <= 5 MB; file asli wajib PNG/JPG/JPEG/PDF/ZIP <= 25 MB.
   - Alur publishArtwork(...):
     a. Tahap 1: Upload pratinjau ke bucket 'rupaka-media' path 'previews/{artworkId}/{fileName}'.
     b. Tahap 2: Upload file asli ke bucket 'rupaka-media' path 'assets/{artworkId}/{fileName}'.
     c. Tahap 3: Insert ke tabel `artworks` lalu insert ke tabel `artwork_assets` (file_url menyimpan path relatif storage, plus file_name & file_size_bytes). Jika insert `artwork_assets` gagal, lakukan rollback hapus baris `artworks`.
   - Method hasCreatorQris(userId) untuk mengecek apakah kolom qris_image_url di tabel `profiles` sudah terisi.
2. lib/features/publish/presentation/providers/publish_provider.dart (ChangeNotifier):
   - Ekspos progress bertahap (uploadStepLabel & uploadProgress 0.0–1.0: "1/3 Mengunggah pratinjau...", "2/3 Mengunggah file asli...", "3/3 Menyimpan katalog..."), isSubmitting, dan errorMessage Bahasa Indonesia.

Jalankan `flutter analyze` hingga 0 error/warning dan buatkan ringkasan untuk docs/ai-log/anggota-3.md.
```

---

## Prompt T12 — Form Publish, Picker Pratinjau/File Asli & 3 Lisensi
**Pastikan di branch kamu:** `git checkout anggota-3-tri && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4), docs/SRS.md (FR-12), dan docs/UI_UX_FLOW.md (Bagian 4 & 5).
Saya Anggota 3 (Ni Komang Tri Lindyasari). Kerjakan task T12 (FR-12) HANYA di lib/features/publish/.

Yang wajib dibuat di T12:
1. lib/features/publish/presentation/widgets/license_selector.dart:
   - 3 pilihan kartu radio yang jelas (tanpa nested card, border 1px): Personal (Gratis / Rp 0), Komersial (Berbayar), dan Eksklusif (Berbayar 1x Jual — otomatis Sold Out).
2. lib/features/publish/presentation/screens/publish_screen.dart:
   - Gunakan Form + GlobalKey<FormState>.
   - Area pilih Pratinjau Gambar (pakai MediaPickerService.pickImage + pilihan Kamera/Galeri lewat showRupakaSheet) dan area pilih File Asli Karya (pakai MediaPickerService.pickAssetFile mendukung PNG/JPG/PDF/ZIP, tampilkan nama & ukuran file).
   - Input judul (3-100 char), deskripsi (min 10 char), dropdown/chip 5 kategori (ilustrasi, template, fotografi, preset, ebook), LicenseSelector, dan input harga:
     * Jika Personal -> otomatis isi 0 dan disable input harga.
     * Jika Komersial/Eksklusif -> wajib integer >= 1000 (Rp 1.000). Jika kreator belum memasang QRIS, tampilkan banner peringatan dengan tombol pintasan ke QrisSetupScreen.
   - Saat submit berjalan, tampilkan progress bar 3 tahap (LinearProgressIndicator + label langkah) dan tombol RupakaButton dalam state loading. Setelah sukses, tampilkan showRupakaSnackBar sukses dan reset form.
   - Semua warna wajib lewat Theme.of(context) / AppColors (Light & Dark Mode).

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-3.md.
```

---

## Prompt T13 — Deteksi Lokasi GPS Saat Publish
**Pastikan di branch kamu:** `git checkout anggota-3-tri && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-13), dan docs/SDD.md.
Saya Anggota 3 (Ni Komang Tri Lindyasari). Kerjakan task T13 (FR-13) HANYA di lib/features/publish/.

Yang wajib dibuat di T13:
1. Tambahkan field input Kota (editable) dan tombol "Deteksi Lokasi GPS" (minHeight: 48) di PublishScreen.
2. Saat tombol ditekan, panggil LocationService dari lib/core/services/location_service.dart untuk mengambil latitude & longitude perangkat.
3. Tampilkan status koordinat terdeteksi secara ringkas di UI dan kirim city, latitude, longitude saat submit ke PublishRepository agar karya muncul pada fitur "Kreator Terdekat" milik Anggota 2.
4. Jika izin GPS ditolak, tampilkan pesan ramah via showRupakaSnackBar tanpa mengganggu proses publish (kota tetap bisa diketik manual).

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-3.md.
```

---

## Prompt T14 — Auto-Save & Pemulihan Draf Lokal (`shared_preferences`)
**Pastikan di branch kamu:** `git checkout anggota-3-tri && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-14), dan docs/SDD.md (Bagian 7 — key 'rupaka_publish_draft_v1').
Saya Anggota 3 (Ni Komang Tri Lindyasari). Kerjakan task T14 (FR-14) HANYA di lib/features/publish/.

Yang wajib dibuat di T14:
1. Buat lib/features/publish/data/draft_storage_service.dart memakai shared_preferences dengan key tetap 'rupaka_publish_draft_v1' untuk menyimpan/memuat/menghapus JSON { title, description, category, licenseType, price, city, latitude, longitude, savedAt }.
2. Buat lib/features/publish/presentation/widgets/draft_banner.dart yang tampil di bagian atas PublishScreen saat ada draf tersimpan (dengan tombol "Pulihkan Draf" dan "Hapus").
3. Aktifkan auto-save debounce 500ms setiap kali pengguna mengubah input form, dan otomatis hapus draf setelah karya berhasil dipublikasikan.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-3.md.
```

---

## Prompt T15 — Halaman "Karyaku" (Kelola & Arsipkan Karya)
**Pastikan di branch kamu:** `git checkout anggota-3-tri && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-15), dan docs/UI_UX_FLOW.md.
Saya Anggota 3 (Ni Komang Tri Lindyasari). Kerjakan task T15 (FR-15) HANYA di lib/features/publish/.

Yang wajib dibuat di T15:
1. Tambahkan method fetchMyArtworks(creatorId), updateArtworkMetadata(id, title, description, price), dan toggleArchiveStatus(id, newStatus) di PublishRepository.
2. Buat lib/features/publish/presentation/providers/my_artworks_provider.dart (ChangeNotifier).
3. Buat lib/features/publish/presentation/screens/my_artworks_screen.dart (dapat diakses dari AppBar PublishScreen):
   - Tampilkan seluruh karya milik pengguna login lengkap dengan badge status ('Active', 'Sold Out', 'Archived').
   - Aksi Edit metadata lewat showRupakaSheet (dilarang mengubah harga jika status == 'sold_out').
   - Aksi Arsipkan / Aktifkan Kembali lewat showRupakaDialog konfirmasi (nonaktif untuk karya 'sold_out').
   - Tangani state Loading (OrderListSkeleton), Empty (RupakaEmptyState dengan CTA "Unggah Karya Pertama"), dan Error (RupakaErrorView).

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-3.md.
```

---

## Prompt Cek Akhir Sebelum Pull Request
```text
Audit seluruh file di lib/features/publish/ terhadap AGENTS.md dan docs/UI_UX_FLOW.md:
1. Tidak ada pemanggilan Supabase langsung dari Screen/Widget.
2. Validasi file (pratinjau <= 5MB, file asli PNG/JPG/PDF/ZIP <= 25MB) dan aturan harga Personal = 0 sudah ketat.
3. Tidak ada warna hex hardcode (aman di Light & Dark Mode) dan menggunakan Shared UI Kit (RupakaButton, showRupakaSheet, showRupakaDialog, showRupakaSnackBar).
4. Jalankan `flutter analyze` hingga 0 error/warning, lalu buatkan entri log untuk docs/ai-log/anggota-3.md.
```
