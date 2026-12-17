# AI Collaboration Log — Anggota 4

- **Nama:** Gena Anggarani
- **NIM:** `2415051038`
- **Peran:** Detail Karya Watermark, Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal
- **Daftar Task:** T16–T20
- **Folder Kepemilikan:** `lib/features/detail_checkout/`

---

## Template Catatan Sesi Vibe Coding (Alur 11b)

### [YYYY-MM-DD] — [ID Task, misal: T01]
- **Tujuan:** ...
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md`, `docs/SRS.md`, `docs/SDD.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:** ...
- **File yang Dibuat / Diubah:** ...
- **Verifikasi:** (`flutter analyze` / `flutter test` / uji Light & Dark Mode di perangkat)
- **Catatan / Koreksi Manual:** ...

---

### [2026-12-17] — T16–T20 (FR-16 s.d. FR-20: Detail Karya Watermark, Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal)
- **Tujuan:** Mengimplementasikan seluruh modul Anggota 4 di `lib/features/detail_checkout/` dengan arsitektur berlapis `Screen → Provider → Repository`, mendukung Light Mode (*Botanical Cream*) & Dark Mode (*Deep Forest Night*), proteksi watermark diagonal, klaim gratis via RPC `claim_free_artwork`, checkout QRIS dengan bingkai putih `#FFFFFF`, dan notifikasi lokal transaksi.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md` (Bagian 4.1, 4.3, 4.4), `docs/SRS.md` (`FR-16`–`FR-20`, Matriks Izin Android 13+ & Edge Cases), `docs/SDD.md`, `docs/UI_UX_FLOW.md` (Bagian 4 & 5), `docs/prompts/prompt-anggota-4-gena.md`
- **Skill Aktif yang Dibaca:** `ponytail`, `ui-ux-pro-max`, `design-taste-frontend`, `hallmark`
- **Prompt / Instruksi ke AI:** Mengerjakan `T16`–`T20` hanya di folder `lib/features/detail_checkout/` pada branch `anggota-4-gena`, lalu melakukan audit kepatuhan `AGENTS.md` dan `docs/UI_UX_FLOW.md`.
- **File yang Dibuat / Diubah:**
  - `lib/features/detail_checkout/data/detail_checkout_repository.dart`:
    - `fetchArtworkDetail(artworkId)`: query `artworks` + join `profiles` (termasuk `qris_image_url`) + Signed URL pratinjau, avatar, dan QRIS.
    - `fetchUserOrderStatus(artworkId, buyerId)`: memeriksa order pengguna (`approved` > `pending` > `rejected`).
    - `fetchArtworkReviews(artworkId)`: daftar ulasan terverifikasi + profil pembeli.
    - `claimFreeArtwork(artworkId)`: memanggil RPC `claim_free_artwork(p_artwork_id)` (bukan insert langsung `orders.status = 'approved'`).
    - `fetchCreatorPaidRecommendations(creatorId, excludeArtworkId)`: maks 4 karya berbayar `active` kreator yang sama + Signed URL pratinjau.
    - `submitPaidOrder(...)`: validasi karya aktif/berbayar/QRIS, validasi gambar ≤ 5 MB (JPG/PNG), upload ke `rupaka-media/payment-proofs/{orderId}/{fileName}` dengan `orderId` UUID v4 agar cocok dengan kebijakan RLS `SELECT` pembeli & kreator, lalu insert `orders` (`status = 'pending'`), dengan pembersihan objek storage jika insert gagal.
  - `lib/features/detail_checkout/presentation/providers/artwork_detail_provider.dart` (`ChangeNotifier`): state loading/error/claiming, logika `shouldShowWatermark`, `claimFreeArtwork()` + `LocalNotificationService` (`"Klaim Karya Berhasil"`), dan `markPendingOrder()`.
  - `lib/features/detail_checkout/presentation/providers/checkout_provider.dart` (`ChangeNotifier`): validasi `artwork.isActive` & `hasCreatorQris`, picker gambar via `MediaPickerService`, dan `submitPaymentProof()` + `LocalNotificationService` (`"Bukti Pembayaran Terkirim"`).
  - `lib/features/detail_checkout/presentation/widgets/watermark_preview.dart`: `Hero(tag: 'artwork-${artwork.id}')`, `WatermarkOverlay` diagonal (`RUPAKA • PREVIEW`) kondisional, dan tap ke `showRupakaImageLightbox` (`InteractiveViewer`, watermark tetap terjaga).
  - `lib/features/detail_checkout/presentation/widgets/license_summary_card.dart`: poin hak & larangan eksplisit untuk `Personal`, `Komersial`, dan `Eksklusif (1x Jual)` dengan border `1px` dan ikon Material (tanpa nested card / emoji).
  - `lib/features/detail_checkout/presentation/widgets/verified_reviews_section.dart`: daftar ulasan terverifikasi (rating bintang 1–5, lencana `"Pembeli Terverifikasi"`, komentar, tanggal) dan empty state ringkas.
  - `lib/features/detail_checkout/presentation/widgets/traktir_qris_sheet.dart`: bingkai QRIS putih murni (`colors.qrisSurface` = `#FFFFFF`) + padding `12dp` + lightbox zoom.
  - `lib/features/detail_checkout/presentation/widgets/claim_success_sheet.dart`: kode lisensi `RPK-YYYY-XXXXXX` (`JetBrains Mono`), tombol `"Salin"` → `"Disalin"` + `HapticFeedback` + `showRupakaSnackBar`, tombol `"Traktir Kreator (QRIS)"` kondisional, dan carousel horizontal maks 4 karya berbayar kreator.
  - `lib/features/detail_checkout/presentation/screens/artwork_detail_screen.dart` & `checkout_qris_screen.dart`: state `DetailSkeleton`, `RupakaErrorView`, `RupakaEmptyState`, sticky CTA bar 6 kondisi, serta validasi `sold_out` & QRIS kosong (`"Kreator belum melengkapi QRIS pembayaran"`).
  - `test/unit/detail_checkout_test.dart` & `test/widget/detail_checkout_test.dart`: 10 unit & widget test (watermark, RPC klaim gratis, rekomendasi berbayar, notifikasi lokal termasuk penolakan izin Android 13+, bingkai putih QRIS di Dark Mode, dan blokir checkout saat QRIS kosong / `sold_out`).
- **Verifikasi:**
  - Audit regex pada `lib/features/detail_checkout/**`: 0 warna hex hardcode (`Color(0x...)`), 0 `Supabase` di luar `detail_checkout_repository.dart`, 0 `Card` bertumpuk / `AlertDialog` / `CircularProgressIndicator` polos.
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **27/27** test (17 test fondasi/auth/shared kit + 10 unit & widget test modul `detail_checkout`).
- **Catatan Integrasi untuk Ketua (Rendi) saat Merge:**
  - Daftarkan route `AppRoutes.artworkDetail` → `ArtworkDetailScreen(artworkId: ...)` dan `AppRoutes.checkoutQris` → `CheckoutQrisScreen(...)` di `lib/core/router/app_router.dart` (saat ini navigasi dari Detail ke Checkout sudah terhubung langsung lewat `MaterialPageRoute` tanpa mengubah `app_router.dart`).
