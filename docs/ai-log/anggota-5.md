# AI Collaboration Log — Anggota 5

- **Nama:** I Ketut Alit Junaedi Wardana
- **NIM:** `2415051050`
- **Branch Tetap:** `anggota-5-alit`
- **Peran:** Pesanan Masuk (Verifikasi RPC + Auto Sold Out), Koleksi Saya (RLS), Sertifikat Offline & Verified Review
- **Daftar Task:** T21–T25
- **Folder Kepemilikan:** `lib/features/orders_collection/`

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

### [2026-12-17] — T21 & T22 (FR-21 & FR-22: Pesanan Masuk & Verifikasi RPC Atomik)
- **Tujuan:** Membangun daftar Pesanan Masuk kreator dengan filter status, pratinjau bukti transfer QRIS yang dapat diperbesar (`showRupakaImageLightbox`), serta verifikasi `Setujui` / `Tolak` melalui RPC atomik Supabase (`approve_rupaka_order` & `reject_rupaka_order`) di branch `anggota-5-alit` (berbasis `ea368da`, tema **Botanical Cream / Deep Forest Night**).
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md` (Bagian 4.5), `docs/SRS.md` (`FR-21`–`FR-22`), `docs/SDD.md` (Bagian 3.3, 4, 6.2), `docs/UI_UX_FLOW.md` (Layar #11), `docs/prompts/prompt-anggota-5-alit.md`
- **Prompt / Instruksi ke AI:** Mengerjakan `T21`–`T22` hanya di `lib/features/orders_collection/` dengan pola `Screen → Provider → Repository`, tanpa akses `Supabase.instance.client` di UI, tanpa warna hex hardcode (memakai `context.rupakaColors` / `Theme.of(context)`), dan memakai Shared UI & Motion Kit (`OrderListSkeleton`, `RupakaButton`, `showRupakaDialog`, `showRupakaSnackBar`, `showRupakaImageLightbox`, `LicenseBadge`, `RupakaEmptyState`, `RupakaErrorView`).
- **File yang Dibuat / Diubah:**
  - `lib/features/orders_collection/data/orders_collection_helpers.dart` (deteksi error offline, pemetaan error Supabase ke Bahasa Indonesia, helper Signed URL opsional)
  - `lib/features/orders_collection/data/orders_repository.dart` (`fetchIncomingOrders` dengan disambiguasi FK `buyer:profiles!orders_buyer_id_fkey` + Signed URL bukti bayar 5 menit, `approveOrder` via RPC `approve_rupaka_order`, `rejectOrder` via RPC `reject_rupaka_order` dengan validasi alasan ≥ 5 karakter)
  - `lib/features/orders_collection/presentation/providers/incoming_orders_provider.dart` (filter `all`/`pending`/`approved`/`rejected`, count aktual, sinkronisasi lokal otomatis `sold_out` & penolakan order `pending` lain pada karya `exclusive` + silent refresh pasca-RPC)
  - `lib/features/orders_collection/presentation/widgets/order_status_badge.dart`
  - `lib/features/orders_collection/presentation/widgets/order_verification_card.dart` (border `1px`, tanpa *nested card*, nominal `JetBrains Mono`, pratinjau bukti transfer zoomable dengan `Hero` + `showRupakaImageLightbox`, tombol `Tolak` & `Setujui`)
  - `lib/features/orders_collection/presentation/screens/incoming_orders_screen.dart` (chip filter sentuh minimal `48dp`, dialog konfirmasi khusus karya `exclusive`, dialog tolak wajib alasan ≥ 5 karakter dengan error inline, pull-to-refresh, state `Loading`/`Empty`/`Error`)
- **Verifikasi:** Tercakup dalam `flutter analyze` (**No issues found!**) dan `flutter test` (`test/unit/orders_collection_test.dart` & `test/widget/orders_collection_widget_test.dart`).
- **Catatan / Koreksi Manual:** Menggunakan hint FK eksplisit PostgREST (`orders_buyer_id_fkey`) karena tabel `orders` memiliki dua relasi ke `profiles` (`buyer_id` dan `creator_id`).

---

### [2026-12-17] — T23, T24 & T25 (FR-23–FR-25: Koleksi Saya, Sertifikat Offline, Verified Review & Tab Aktivitas)
- **Tujuan:** Membangun layar Koleksi Saya pembeli (`approved`) dengan unduh file asli terproteksi RLS `artwork_assets` (Signed URL 60 detik via `url_launcher`), Kartu Sertifikat Lisensi Offline (`shared_preferences` key `rupaka_offline_certs_v1`), fitur *Verified Review* (`rating` 1–5 & komentar ≥ 5 karakter), serta wrapper `ActivityScreen` untuk Tab 3 (`Aktivitas`) pada branch `anggota-5-alit`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/PRD.md` (Bagian 4.6), `docs/SRS.md` (`FR-23`–`FR-25`, `NFR-01`, `NFR-04`), `docs/SDD.md` (Bagian 3.2, 4, 7), `docs/UI_UX_FLOW.md` (Layar #11–#12), `docs/prompts/prompt-anggota-5-alit.md`
- **Prompt / Instruksi ke AI:** Mengerjakan `T23`–`T25` hanya di `lib/features/orders_collection/` dengan tetap menjaga batas kepemilikan folder (tidak mengedit `lib/core/` maupun `lib/main.dart`), memastikan sertifikat 100% dapat dibuka offline, dan menyiapkan `ActivityScreen` siap pasang ke `MainShellScreen(activityTab: ...)`.
- **File yang Dibuat / Diubah:**
  - `lib/features/orders_collection/data/collection_repository.dart` (`OfflineCertificate` dengan 8 key JSON camelCase sesuai SDD + field opsional `buyerId`/`artworkId`/`creatorId` untuk isolasi cache antar-akun, `fetchMyCollection`, `getSecureDownloadUrl` dengan RLS `artwork_assets` + Signed URL 60 detik, `saveOfflineCertificates`, `loadOfflineCertificates`)
  - `lib/features/orders_collection/data/review_repository.dart` (`hasReviewedOrder`, `fetchReviewedOrderIds` memanfaatkan indeks `idx_reviews_buyer`, `submitReview`, pemetaan error duplikat `23505` & RLS `42501`)
  - `lib/features/orders_collection/presentation/providers/collection_provider.dart` (sinkronisasi cache offline saat fetch sukses, fallback otomatis ke `rupaka_offline_certs_v1` + `isOffline` saat jaringan terputus, pesan informatif saat offline tanpa cache, blokir unduhan saat offline)
  - `lib/features/orders_collection/presentation/providers/review_provider.dart`
  - `lib/features/orders_collection/presentation/widgets/certificate_card.dart` (border tipis ganda editorial, `RupakaBrandMark` logo resmi Rupaka, lencana `TERVERIFIKASI`, kode lisensi `JetBrains Mono` + tombol salin beranimasi `Salin → Disalin` + `HapticFeedback` + `showRupakaSnackBar`)
  - `lib/features/orders_collection/presentation/screens/license_certificate_screen.dart` (mendukung `OfflineCertificate` langsung, `fromOrder`, maupun muat offline berdasarkan `orderId`)
  - `lib/features/orders_collection/presentation/widgets/verified_review_section.dart` (`showVerifiedReviewSheet` dengan `ChangeNotifierProvider.value` agar aman di route overlay, 5 bintang target sentuh `48dp`, validasi rating & komentar ≥ 5 karakter)
  - `lib/features/orders_collection/presentation/screens/collection_screen.dart` (layout responsif tombol `Lihat Sertifikat` & `Unduh File Asli` agar bebas *overflow* di layar `360px`, badge `Sudah Diulas` / tombol `Beri Ulasan`, `OfflineBanner`)
  - `lib/features/orders_collection/presentation/screens/activity_screen.dart` (wrapper Tab `Aktivitas` dengan segmented switcher `Koleksi Saya` & `Pesanan Masuk` serta `MultiProvider` modul)
  - `test/unit/orders_collection_test.dart`, `test/widget/orders_collection_widget_test.dart`
- **Verifikasi:**
  - Audit regex pada `lib/features/orders_collection/`: **0** warna hex hardcode, **0** referensi `Supabase` / `Card(` di `presentation/`, **0** `CircularProgressIndicator` / `AlertDialog` kustom.
  - `flutter analyze` menghasilkan **No issues found!** (0 error, 0 warning, 0 info).
  - `flutter test` lulus **27/27** test (10 test baru untuk `T21`–`T25` mencakup Light & Dark Mode + 17 test bawaan).
- **Catatan / Koreksi Manual:**
  - Pada `storage_client 2.8.1`, parameter `download` di `createSignedUrl` bertipe `DownloadBehavior` (bukan `bool`), sehingga disesuaikan menggunakan `DownloadBehavior.named(fileName)` / `DownloadBehavior.withOriginalName`.
  - Pada mode *reduced motion* (`disableAnimations: true`), `lib/core/widgets/offline_banner.dart` melempar assertion `RenderAnimatedSize` ketika `isOffline` berubah `false → true` dengan `Duration.zero`. Karena `lib/core/` adalah milik Anggota 1, dipasang guard lokal sementara (`if (!MediaQuery.disableAnimationsOf(context) || isOffline)`) di `CollectionScreen` dan `LicenseCertificateScreen` serta dicatat untuk koordinasi perbaikan di `lib/core/`.
  - Tidak mengubah `lib/core/router/main_shell_screen.dart` maupun `lib/core/router/app_router.dart`; pada PR integrasi akhir, Ketua (Rendi) cukup memasang `ActivityScreen()` ke `MainShellScreen(activityTab: const ActivityScreen())` dan `LicenseCertificateScreen` ke route `AppRoutes.licenseCertificate`.
