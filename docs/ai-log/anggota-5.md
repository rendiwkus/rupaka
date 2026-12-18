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

---

### [2026-12-18] — U06 (`UFR-06` & `UFR-07`: Verifikasi Keaslian Lisensi, QR Code, Karya Arsip & Hardening Error)
- **Tujuan:** Menyelaraskan modul `orders_collection` dengan spesifikasi `docs/UPDATE_SPEC.md` (`U06`, `UFR-06`, `UFR-07`, `SEC-03`, `SEC-13`, `TEST-03`, `TEST-13`) di branch `anggota-5-alit` (berbasis `31d6e1a`) setelah migrasi `U01` (`20261218144500_security_hardening.sql`) aktif.
- **Dokumen Acuan:** `AGENTS.md`, `docs/UPDATE_SPEC.md` (Bagian 5.3, 6, 7, 8, 9), `supabase/README.md`, `supabase/migrations/20261218144500_security_hardening.sql`
- **Prompt / Instruksi ke AI:** Mengerjakan `U06` dan mengecek `U08` hanya di folder kepemilikan Anggota 5 (`lib/features/orders_collection/`) pada branch `anggota-5-alit`, tanpa mengubah migrasi SQL lama atau `supabase/policies/`.
- **File yang Dibuat / Diubah:**
  - `lib/features/orders_collection/data/orders_collection_helpers.dart` (konstanta `maxRejectionReasonLength = 500` & `maxReviewCommentLength = 1000`, pemetaan error PostgreSQL `40P01`, `22P02`, dan `23514` sesuai `U01`)
  - `lib/features/orders_collection/data/collection_repository.dart` (model `LicenseVerificationResult`, `verifyLicenseCode` memanggil RPC publik `verify_license_code`, `buildVerificationUrl` → `https://verify.rupaka.id/<KODE>`, serta field opsional `artworkStatus` pada `OfflineCertificate`)
  - `lib/features/orders_collection/data/orders_repository.dart` & `review_repository.dart` (validasi batas atas alasan tolak `500` karakter dan komentar ulasan `1000` karakter)
  - `lib/features/orders_collection/presentation/providers/collection_provider.dart`, `incoming_orders_provider.dart`, `review_provider.dart` (state `verifyLicenseCode` di `CollectionProvider`, *silent refresh* saat error non-offline pada verifikasi pesanan, validasi panjang maksimum, serta `clearState()` untuk mencegah state sisa saat logout/ganti akun — `SEC-13`)
  - `lib/features/orders_collection/presentation/widgets/license_qr_code.dart` (encoder & `CustomPainter` QR Code ISO/IEC 18004 Version 4-L pure-Dart dengan quiet zone 4 modul & bingkai putih `colors.qrisSurface`, tanpa mengubah `pubspec.yaml`)
  - `lib/features/orders_collection/presentation/widgets/certificate_card.dart` & `presentation/screens/license_certificate_screen.dart` (tampilan QR Code URL verifikasi, catatan status `Diarsipkan`, panel tombol *Verifikasi Keaslian* online yang menampilkan hasil valid/tidak valid beserta `buyer_masked_name`, nonaktif saat offline, serta melepas guard sementara `OfflineBanner`)
  - `lib/features/orders_collection/presentation/screens/collection_screen.dart` (badge `Diarsipkan` untuk karya arsip milik pembeli yang tetap tampil & bisa diunduh — `TEST-03`, serta melepas guard sementara `OfflineBanner` setelah perbaikan di `lib/core/widgets/offline_banner.dart`)
  - `lib/features/orders_collection/presentation/screens/incoming_orders_screen.dart` (`maxLength: 500` & validator batas atas pada dialog tolak)
  - `lib/features/orders_collection/presentation/screens/activity_screen.dart` (reset `MultiProvider` & `clearState()` saat `AuthProvider.currentUser?.id` berubah/logout)
  - `test/unit/orders_collection_test.dart` & `test/widget/orders_collection_widget_test.dart` (3 test baru untuk `U06`: verifikasi 20 sindrom Reed-Solomon nol & round-trip `QrMatrix`, `verifyLicenseCode` + cache `archived` + `clearState()` + batas 500/1000 + error mapping, serta widget test badge `Diarsipkan`, QR, verifikasi valid/invalid, dan state offline)
- **Verifikasi:**
  - `flutter analyze` seluruh proyek menghasilkan **No issues found!** (dan re-run `flutter analyze test/widget/orders_collection_widget_test.dart` **No issues found!** setelah penyesuaian dismiss `SnackBar` di widget test baru).
  - `flutter test` penuh lulus **78/79**; setelah membersihkan *floating* `SnackBar` sebelum tap kedua di widget test baru + menambah `ValueKey('offline-cert')`, `flutter test test/widget/orders_collection_widget_test.dart` lulus **6/6** (total **79/79**).
  - Audit regex `lib/features/orders_collection/`: 0 warna hex hardcode di kode, 0 akses `Supabase` / `Card(` di `presentation/`.
- **Catatan / Koreksi Manual:**
  - Tidak diperlukan file migrasi SQL baru karena `U01` (`20261218144500_security_hardening.sql`) sudah menyediakan policy `artworks_select_public_or_owner` (akses karya `archived` bagi pembeli) dan RPC `verify_license_code`.
  - Task **`U08`** (*Fase 2 — v2 Produksi*: Edge Functions `process-artwork-upload`, `notify-order-event`, `payment-webhook`, web `verify.rupaka.id`, dan Sentry) **belum dikerjakan** karena merupakan task lintas-tim di luar folder `lib/features/orders_collection/` (`supabase/functions/`, `pubspec.yaml`, proyek web terpisah), bergantung pada `U04`–`U07`, serta membutuhkan kredensial layanan eksternal (FCM, Resend, Midtrans/Xendit, Sentry, Vercel/Cloudflare Pages).

---

### [2026-12-18] — Penyelesaian Lanjutan `UPDATE_SPEC.md` (`U04`, `U05`, `U07`, `U08`)
- **Tujuan:** Menyelesaikan sisa task `docs/UPDATE_SPEC.md` (`U04`, `U05`, `U07`, dan fondasi `U08`) pada branch `anggota-5-alit` atas izin seluruh anggota tim sesuai pengecualian PR bersama di `AGENTS.md`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/UPDATE_SPEC.md` (Bagian 5–9), `supabase/README.md`, `.github/workflows/supabase_validate.yml`, `.github/workflows/supabase_deploy.yml`
- **File yang Dibuat / Diubah:**
  - **`U04` (`lib/features/publish/`):**
    - `data/publish_repository.dart`: rollback penuh (hapus baris `artworks` lebih dahulu bila sudah dibuat, lalu hapus seluruh `uploadedPaths` `previewPath`/`assetPath` di `rupaka-media` saat upload aset / insert `artworks` / insert `artwork_assets` gagal), batas atas deskripsi `5000` karakter & harga `100000000` sesuai constraint `U01`, serta pemetaan error `PostgrestException` (`P0001` trigger Indonesia, `40P01`, `22P02`, `23514` per nama constraint) dan `StorageException` (`409`, `403`, `404`).
    - `presentation/providers/publish_provider.dart` & `my_artworks_provider.dart`: menambah `clearState()` (`SEC-13`) serta validasi batas atas `5000` / `100000000` di `MyArtworksProvider.updateMetadata`.
    - `presentation/screens/publish_screen.dart` & `my_artworks_screen.dart`: menambah teks panduan karya vektor resmi (`UPDATE_SPEC.md` §5.2) di bawah pemilih file asli, validasi `maxLength: 5000` & harga maks. Rp 100.000.000, serta reset provider/body via `ValueKey(currentUserId)` + `clearState()` saat akun `AuthProvider` berubah/logout.
  - **`U05` (`lib/features/detail_checkout/`):**
    - `data/detail_checkout_repository.dart`: `upsert: false` eksplisit pada `submitPaidOrder`, parameter opsional `SupabaseClient? client` untuk pengujian rollback, dan pemetaan error ramah Bahasa Indonesia (`23505` / `idx_orders_unique_active_buyer`, `42501`, `40P01`, `22P02`, `23514`, `P0001` rate-limit/trigger, `StorageException` `413`/`409`/`403`/`404`, `TimeoutException`/`AuthRetryableFetchException`).
  - **`U08` (Fondasi Fase 2 — tanpa kredensial eksternal & tanpa import Deno pihak ketiga):**
    - `supabase/migrations/20261218170000_phase2_production_tables.sql`: tabel idempoten `user_device_tokens` & `reports` (beserta RLS), kolom `orders.external_payment_id` (unique partial index), dan RPC `approve_order_from_webhook` (anti-deadlock & idempoten, khusus `service_role`). Migrasi lama & `supabase/policies/` tidak disentuh.
    - `supabase/functions/process-artwork-upload/index.ts` (validasi path + *magic bytes* PNG/JPG/PDF/ZIP via JWT pemanggil; `watermark_applied: false` ditunda ke Fase 2b), `payment-webhook/index.ts` (verifikasi Midtrans SHA-512 & Xendit `x-callback-token` *constant-time* → RPC `approve_order_from_webhook`), `notify-order-event/index.ts` (DB webhook guarded `x-webhook-secret` → FCM/Resend via `fetch` bila secret tersedia).
    - `supabase/config.toml`: konfigurasi `verify_jwt` per Edge Function + daftar secret yang dibutuhkan.
    - `verify_web/index.html` & `verify_web/config.example.js` (+ `.gitignore` `verify_web/config.js`): halaman statis verifikasi kode lisensi (`verify.rupaka.id/RPK-...`) dengan Light/Dark palette Rupaka, murni `textContent` (tanpa `innerHTML`), memanggil RPC `verify_license_code`.
  - **Test & Checklist:**
    - `test/unit/publish_module_test.dart` (+4 test: batas atas, error mapping `U01`, `clearState`, rollback `HttpServer` loopback 3 titik gagal), `test/widget/publish_module_widget_test.dart` (assertion teks panduan vektor), `test/unit/detail_checkout_test.dart` (+2 test: error mapping `U01`, cleanup `payment-proofs/` + `x-upsert: false` via `HttpServer` loopback).
    - `docs/UPDATE_SPEC.md`: hanya mencentang `[x]` pada `TEST-14`.
- **Verifikasi:**
  - `flutter analyze`: **No issues found!** (11,7 detik).
  - `flutter test`: **85/85 lulus** (`All tests passed!`, termasuk 6 test baru `U04`/`U05` dan test logout cleanup `U03`).
  - Audit regex `lib/features/publish/` & `lib/features/detail_checkout/`: 0 warna hex hardcode di kode (2 hit hanya komentar doc `#FFFFFF`), 0 akses `Supabase` di `presentation/`.
  - Validasi higienitas migrasi (5 file) lulus; smoke test Node 24 (`stripTypeScriptTypes` + mock `Deno`/`fetch`) untuk 3 Edge Functions dan validasi JS/anti-`innerHTML` `verify_web/` lulus.
  - Cek `U07` live (`TEST-01`–`TEST-13`): gagal resolusi host karena `env.json` lokal masih berisi placeholder `your-project-id.supabase.co` dan belum tersedia 2 akun uji — tetap dibiarkan `[ ]`.
  - Uji build APK obfuscated (`flutter build apk --release --dart-define-from-file=env.json --obfuscate --split-debug-info=build/app/outputs/symbols`, maupun `--target-platform android-arm64`): gagal di Gradle Windows (`Could not close incremental caches` pada `:image_picker_android`, `:shared_preferences_android`, `:url_launcher_android`, khas cache inkremental Kotlin lintas drive `D:\` vs `C:\...\.pub-cache`).
- **Catatan / Tindak Lanjut:**
  - `deno` dan `supabase` CLI tidak terpasang lokal sehingga 3 Edge Functions belum di-`deno check` atau di-deploy langsung ke Supabase Cloud (akan otomatis dideploy oleh `.github/workflows/supabase_deploy.yml` saat PR di-merge ke `main`).
  - `sentry_flutter` belum ditambahkan ke `pubspec.yaml` karena belum ada `SENTRY_DSN` (Fase 2); burn-in watermark raster dan OAuth2 JWT minting `FCM_SERVICE_ACCOUNT` juga ditunda ke Fase 2b (ditandai komentar `shortcut:`).
  - Sebelum rilis UAS, isi `env.json` dengan kredensial Supabase asli, jalankan uji `TEST-01`–`TEST-13` langsung pada Supabase Cloud, lalu build ulang APK rilis obfuscated (bila di Windows lintas drive, tambahkan `kotlin.incremental=false` sementara di `android/gradle.properties` atau build lewat mesin Ketua).
