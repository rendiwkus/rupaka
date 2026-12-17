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
