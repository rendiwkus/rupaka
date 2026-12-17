# AI Collaboration Log — Anggota 3

- **Nama:** Ni Komang Tri Lindyasari
- **NIM:** `2415051017`
- **Peran:** Publish, Upload Pratinjau & File Asli (PNG/JPG/PDF/ZIP), GPS, Draf Lokal & Karyaku
- **Daftar Task:** T11–T15
- **Folder Kepemilikan:** `lib/features/publish/`

---

## Template Catatan Sesi Vibe Coding (Alur 11b)

### [2026-12-17] — T11 (FR-11 & NFR-08)
- **Tujuan:** Membangun lapisan data (`PublishRepository`) dan state management (`PublishProvider`) untuk validasi media pratinjau/file asli, unggah biner 3 tahap ke `rupaka-media`, penyimpanan ke 2 tabel (`artworks` & `artwork_assets`) dengan rollback atomik jika insert `artwork_assets` gagal, serta pengecekan status QRIS kreator.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md` (`FR-11` & `NFR-08`), `docs/SDD.md` (Bagian 3 & 4), `docs/TASKS.md`, `docs/prompts/prompt-anggota-3-tri.md`, `supabase/migrations/001_initial_schema.sql`, `supabase/policies/002_rls_and_rpc.sql`
- **Prompt / Instruksi ke AI:** Kerjakan task T11 (FR-11) saja hanya di `lib/features/publish/` menggunakan `Uint8List` / `uploadBinary` (tanpa ketergantungan `dart:io.File` agar kompatibel Android & Web), cek policy RLS & Storage di `supabase/`, lalu jalankan `flutter analyze` hingga 0 error/warning.
- **File yang Dibuat / Diubah:**
  - `lib/features/publish/data/publish_repository.dart` (`PublishMediaFile`, `PublishValidationException`, `PublishRepository`: `publishArtwork`, `hasCreatorQris`, `mapErrorMessage`)
  - `lib/features/publish/presentation/providers/publish_provider.dart` (`PublishProvider` dengan `isSubmitting`, `uploadProgress`, `uploadStepLabel`, `errorMessage`, `checkCreatorQris`, `publishArtwork`)
- **Verifikasi:** `flutter analyze` (0 issues).
- **Catatan / Koreksi Manual:**
  - Policy Storage `rupaka_media_insert_artwork_files` memvalidasi `(storage.foldername(name))[2]` terhadap `artworks.id::text`, sehingga `artworkId` UUID v4 digenerate di repository dan dikirim eksplisit saat insert `artworks` agar path `previews/{artworkId}/...` dan `assets/{artworkId}/...` konsisten dengan RLS.
  - Tidak ada policy `DELETE` pada `storage.objects`, sehingga rollback saat insert `artwork_assets` gagal difokuskan pada penghapusan baris `artworks` (`artworks_delete_owner`).
  - Memakai `Uint8List` + `uploadBinary` agar lintas platform (Android & Chrome Web).

---

### [2026-12-17] — T12 (FR-12: Form Publish, Picker Pratinjau/File Asli & 3 Lisensi)
- **Tujuan:** Membangun UI form publikasi karya (`PublishScreen`) dan pemilih 3 tingkat lisensi (`LicenseSelector`) dengan validasi ketat, dukungan Light & Dark Mode, dan integrasi Shared UI Kit.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md` (Bagian 4), `docs/SRS.md` (`FR-12`), `docs/UI_UX_FLOW.md` (Bagian 4 & 5), `docs/prompts/prompt-anggota-3-tri.md`
- **Prompt / Instruksi ke AI:** Kerjakan task T12 (FR-12) hanya di `lib/features/publish/` tanpa warna hex hardcode, gunakan `Form` + `GlobalKey<FormState>`, picker pratinjau (`image_picker` via `showRupakaSheet`), picker file asli (`file_picker` PNG/JPG/PDF/ZIP), aturan harga Personal = Rp 0 / Komersial & Eksklusif >= Rp 1.000, banner peringatan QRIS, progress 3 tahap (`LinearProgressIndicator`), dan `RupakaButton` loading.
- **File yang Dibuat / Diubah:**
  - `lib/features/publish/presentation/widgets/license_selector.dart` (`LicenseSelector` 3 kartu radio berborder 1px tanpa nested card)
  - `lib/features/publish/presentation/screens/publish_screen.dart` (`PublishScreen` dengan `Form`, picker pratinjau + lightbox, picker file asli, 5 kategori, `LicenseSelector`, validasi harga & peringatan QRIS, progress 3 tahap, dan `showRupakaSnackBar`)
- **Verifikasi:** `flutter analyze lib/features/publish` (`No issues found!`) dan tercakup di `test/widget/publish_module_widget_test.dart`.
- **Catatan / Koreksi Manual:** Menggunakan dependency injection opsional (`previewPicker`, `assetPicker`, `publishProvider`) agar mudah diuji dalam widget test tanpa platform channel.

---

### [2026-12-17] — T13 (FR-13: Deteksi Lokasi GPS Saat Publish)
- **Tujuan:** Menambahkan input Kota editable dan tombol *"Deteksi Lokasi GPS"* pada `PublishScreen` dengan `LocationService` serta fallback ramah jika izin lokasi ditolak.
- **Dokumen Acuan:** `AGENTS.md`, `docs/SRS.md` (`FR-13`), `docs/SDD.md`, `docs/prompts/prompt-anggota-3-tri.md`
- **Prompt / Instruksi ke AI:** Tambahkan field input Kota, tombol *"Deteksi Lokasi GPS"* (`minHeight: 48`), tampilkan ringkasan koordinat terdeteksi, kirim `city`, `latitude`, `longitude` ke `PublishRepository`, dan tampilkan `showRupakaSnackBar` tanpa memblokir publish jika GPS ditolak.
- **File yang Dibuat / Diubah:**
  - `lib/features/publish/presentation/screens/publish_screen.dart` (input `Kota / Daerah`, `RupakaButton` *"Deteksi Lokasi GPS"*, status koordinat GPS + tombol hapus, penanganan `LocationException` + pintasan Pengaturan)
- **Verifikasi:** `flutter analyze lib/features/publish` (`No issues found!`) dan diuji di `test/widget/publish_module_widget_test.dart`.
- **Catatan / Koreksi Manual:** Menyediakan parameter opsional `locationService` pada `PublishScreen` agar pengujian GPS sukses dan gagal berjalan deterministik.

---

### [2026-12-17] — T14 (FR-14: Auto-Save & Pemulihan Draf Lokal)
- **Tujuan:** Menyimpan otomatis input form Publish ke `shared_preferences` (`rupaka_publish_draft_v1`) dengan debounce 500ms, menampilkan `DraftBanner` (*Pulihkan Draf* / *Hapus*), dan menghapus draf otomatis setelah publish berhasil.
- **Dokumen Acuan:** `AGENTS.md`, `docs/SRS.md` (`FR-14`), `docs/SDD.md` (Bagian 7), `docs/prompts/prompt-anggota-3-tri.md`
- **Prompt / Instruksi ke AI:** Buat `DraftStorageService` dengan key `rupaka_publish_draft_v1`, `DraftBanner`, serta aktifkan auto-save debounce 500ms dan hapus otomatis setelah publikasi berhasil di `PublishScreen`.
- **File yang Dibuat / Diubah:**
  - `lib/features/publish/data/draft_storage_service.dart` (`PublishDraft` & `DraftStorageService` dengan schema JSON SDD Bagian 7)
  - `lib/features/publish/presentation/widgets/draft_banner.dart` (`DraftBanner` dengan tombol *"Pulihkan Draf"* dan *"Hapus"*)
  - `lib/features/publish/presentation/screens/publish_screen.dart` (auto-save debounce 500ms, pemulihan/penghapusan draf, hapus otomatis pasca-publish)
- **Verifikasi:** `flutter analyze lib/features/publish` (`No issues found!`) serta unit & widget test pada Light dan Dark Mode.
- **Catatan / Koreksi Manual:** Menambahkan guard `_suppressDraftAutoSave` saat pemulihan draf dan reset form agar controller listener tidak memicu auto-save ulang secara tidak perlu.

---

### [2026-12-17] — T15 (FR-15) & Audit Akhir Modul Publish
- **Tujuan:** Membangun halaman *"Karyaku"* (`MyArtworksScreen`), `MyArtworksProvider`, dan method manajemen karya di `PublishRepository`, sekaligus mengaudit seluruh modul terhadap aturan arsitektur dan anti-slop.
- **Dokumen Acuan:** `AGENTS.md`, `docs/SRS.md` (`FR-15`), `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/prompts/prompt-anggota-3-tri.md`
- **Prompt / Instruksi ke AI:** Tambahkan `fetchMyArtworks`, `updateArtworkMetadata`, dan `toggleArchiveStatus` di `PublishRepository`, buat `MyArtworksProvider` dan `MyArtworksScreen` dengan badge `Active`/`Sold Out`/`Archived`, edit via `showRupakaSheet` (harga terkunci jika `sold_out`), arsip/aktifkan via `showRupakaDialog` (nonaktif jika `sold_out`), serta tangani state `Loading` (`OrderListSkeleton`), `Empty` (`"Unggah Karya Pertama"`), dan `Error` (`RupakaErrorView`).
- **File yang Dibuat / Diubah:**
  - `lib/features/publish/data/publish_repository.dart` (`fetchMyArtworks`, `updateArtworkMetadata`, `toggleArchiveStatus`, `_createOptionalSignedUrl`)
  - `lib/features/publish/presentation/providers/my_artworks_provider.dart` (`MyArtworksProvider`)
  - `lib/features/publish/presentation/screens/my_artworks_screen.dart` (`MyArtworksScreen`)
  - `lib/features/publish/presentation/screens/publish_screen.dart` (tombol AppBar `Karyaku` menavigasi ke `MyArtworksScreen`)
  - `test/unit/publish_module_test.dart`, `test/widget/publish_module_widget_test.dart`
- **Verifikasi:**
  - Audit regex pada `lib/features/publish/presentation/**/*.dart`: **0** pemanggilan `Supabase`, **0** warna hex hardcode (`Color(0x`/`Colors.`), **0** `Card(` / `CircularProgressIndicator` / `AlertDialog` kustom.
  - `flutter analyze` pada seluruh proyek: **No issues found!** (0 error, 0 warning).
  - `flutter test`: **40/40** test lulus (6 unit test baru di `test/unit/publish_module_test.dart` + 4 widget test baru di `test/widget/publish_module_widget_test.dart` mencakup Light & Dark Mode + 30 test proyek lainnya).
- **Catatan / Koreksi Manual:**
  - `lib/core/router/main_shell_screen.dart` dan `lib/core/router/app_router.dart` tidak diubah karena di luar folder kepemilikan Anggota 3. Saat merge ke `main`, Ketua (Rendi) perlu memasang `const PublishScreen()` ke `MainShellScreen(publishTab: ...)` dan `const MyArtworksScreen()` ke route `AppRoutes.myArtworks`.
