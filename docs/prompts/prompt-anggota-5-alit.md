# Panduan Prompt Vibe Coding — Anggota 5

- **Nama:** I Ketut Alit Junaedi Wardana (`2415051050`)
- **Branch Tetap:** `anggota-5-alit`
- **Peran:** Pesanan Masuk (Verifikasi RPC + Auto `sold_out`), Koleksi Saya (RLS + Signed URL), Sertifikat Lisensi Offline & Verified Review
- **Folder Kepemilikan:** `lib/features/orders_collection/`
- **Task:** `T21` – `T25` (`FR-21` – `FR-25`)
- **Log AI:** `docs/ai-log/anggota-5.md`

> **Langkah Pertama Sebelum Mulai (Wajib):**
> ```bash
> git fetch origin
> git checkout anggota-5-alit
> git pull origin main
> ```
> Fondasi `T01`–`T03` sudah ada di `main`! **Instruksi Wajib ke AI:** Selalu baca dulu file aktual di `lib/models/`, `lib/core/theme/app_colors.dart` (`context.rupakaColors`), `lib/core/widgets/`, dan `lib/core/router/app_router.dart` sebelum menulis kode agar 100% cocok dengan kontrak proyek.

---

## Prompt T21 — Daftar Pesanan Masuk Kreator & Pratinjau Bukti Transfer
**Pastikan di branch kamu:** `git checkout anggota-5-alit && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-21), docs/SDD.md, dan docs/UI_UX_FLOW.md.
Gunakan prinsip ponytail (minimal & bersih). Saya Anggota 5 (I Ketut Alit Junaedi Wardana - 2415051050).
Kerjakan task T21 (FR-21) HANYA di folder lib/features/orders_collection/ dengan pola Screen -> Provider -> Repository.

Yang wajib dibuat di T21:
1. lib/features/orders_collection/data/orders_repository.dart:
   - Method fetchIncomingOrders(creatorId): ambil `orders` dengan creator_id = creatorId, join data `artworks` (title, license_type, status) dan `profiles` pembeli (full_name, username), urut created_at DESC.
   - Generate Signed URL sementara (5 menit) dari bucket 'rupaka-media' untuk payment_proof_url agar kreator bisa melihat bukti transfer dengan aman.
2. lib/features/orders_collection/presentation/providers/incoming_orders_provider.dart (ChangeNotifier) dengan filter status ('all', 'pending', 'approved', 'rejected').
3. lib/features/orders_collection/presentation/widgets/order_verification_card.dart & presentation/screens/incoming_orders_screen.dart:
   - Tampilkan chip filter status, kartu pesanan (border 1px, tanpa nested card), nominal (JetBrains Mono), badge status, dan pratinjau gambar bukti transfer yang dapat diklik untuk zoom penuh lewat showRupakaImageLightbox.
   - Tangani state Loading (OrderListSkeleton), Empty (RupakaEmptyState), Error (RupakaErrorView), dan pastikan mendukung Light & Dark Mode tanpa warna hex hardcode.

Jalankan `flutter analyze` hingga 0 error/warning dan buatkan ringkasan untuk docs/ai-log/anggota-5.md.
```

---

## Prompt T22 — Verifikasi Pesanan via RPC Atomik (Approve + Auto `sold_out` / Reject)
**Pastikan di branch kamu:** `git checkout anggota-5-alit && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.5), docs/SRS.md (FR-22 & Edge Cases), dan docs/SDD.md (RPC approve_rupaka_order & reject_rupaka_order).
Saya Anggota 5 (I Ketut Alit Junaedi Wardana). Kerjakan task T22 (FR-22) HANYA di lib/features/orders_collection/.

Yang wajib dibuat di T22:
1. Di OrdersRepository:
   - approveOrder(orderId): WAJIB memanggil RPC `approve_rupaka_order(p_order_id: orderId)` di Supabase (agar penerbitan RPK-YYYY-XXXXXX, perubahan artworks.status = 'sold_out' untuk karya Eksklusif, dan penolakan otomatis order pending lain berjalan atomik di database!).
   - rejectOrder(orderId, reason): validasi reason.trim().length >= 5, lalu WAJIB memanggil RPC `reject_rupaka_order(p_order_id: orderId, p_reason: reason.trim())`.
2. Di IncomingOrdersScreen / OrderVerificationCard (khusus pesanan berstatus 'pending'):
   - Tombol "Setujui" (RupakaButton): jika karya berlisensi 'exclusive', tampilkan konfirmasi showRupakaDialog terlebih dahulu yang menegaskan karya akan otomatis menjadi Sold Out permanen dan menolak pesanan pending lainnya.
   - Tombol "Tolak": buka showRupakaDialog dengan input alasan penolakan wajib minimal 5 karakter (tampilkan pesan error inline jika < 5 karakter).
   - Setelah sukses, refresh daftar pesanan + tampilkan showRupakaSnackBar konfirmasi + HapticFeedback.lightImpact().

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-5.md.
```

---

## Prompt T23 — Halaman "Koleksi Saya" & Unduh File Asli Terproteksi RLS
**Pastikan di branch kamu:** `git checkout anggota-5-alit && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-23 & NFR-01), docs/SDD.md (Bagian 3.2 & 4), dan docs/UI_UX_FLOW.md.
Saya Anggota 5 (I Ketut Alit Junaedi Wardana). Kerjakan task T23 (FR-23) HANYA di lib/features/orders_collection/.

Yang wajib dibuat di T23:
1. lib/features/orders_collection/data/collection_repository.dart:
   - fetchMyCollection(buyerId): ambil `orders` dengan buyer_id = buyerId dan status = 'approved', join `artworks` & `profiles` kreator.
   - getSecureDownloadUrl(artworkId): query tabel `artwork_assets` (yang dikunci RLS hanya untuk pembeli approved) untuk mengambil path file_url, lalu panggil supabase.storage.from('rupaka-media').createSignedUrl(fileUrl, 60, download: true) (masa berlaku 60 detik).
2. lib/features/orders_collection/presentation/providers/collection_provider.dart (ChangeNotifier).
3. lib/features/orders_collection/presentation/screens/collection_screen.dart (dan wrapper layar Tab Aktivitas yang menggabungkan TabBar "Koleksi Saya" & "Pesanan Masuk"):
   - Tampilkan kartu koleksi milik pembeli dengan Kode Lisensi (JetBrains Mono), tombol "Lihat Sertifikat", dan tombol "Unduh File Asli" (membuka Signed URL 60 detik via url_launcher + state loading di tombol).

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-5.md.
```

---

## Prompt T24 — Kartu Sertifikat Lisensi Offline (`shared_preferences`)
**Pastikan di branch kamu:** `git checkout anggota-5-alit && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-24 & NFR-04), docs/SDD.md (Bagian 7 — key 'rupaka_offline_certs_v1'), dan docs/UI_UX_FLOW.md (Layar #12).
Saya Anggota 5 (I Ketut Alit Junaedi Wardana). Kerjakan task T24 (FR-24) HANYA di lib/features/orders_collection/.

Yang wajib dibuat di T24:
1. Di CollectionRepository:
   - Simpan snapshot koleksi approved ke shared_preferences dengan key tetap 'rupaka_offline_certs_v1' (JSON array berisi orderId, licenseCode, artworkTitle, creatorName, buyerName, licenseType, verifiedAt, previewSignedUrl) setiap kali fetch online sukses.
   - Saat perangkat offline, CollectionProvider memuat daftar koleksi dari 'rupaka_offline_certs_v1' dan menampilkan OfflineBanner di atas CollectionScreen.
2. Buat lib/features/orders_collection/presentation/widgets/certificate_card.dart & presentation/screens/license_certificate_screen.dart:
   - Desain sertifikat editorial (border tipis ganda, lencana "TERVERIFIKASI" warna success, Kode Lisensi RPK-YYYY-XXXXXX besar dalam font JetBrains Mono + tombol "Salin" beranimasi Salin -> Disalin + HapticFeedback + showRupakaSnackBar, judul karya, jenis lisensi, nama kreator, nama pembeli, dan tanggal verifikasi).
   - 100% dapat dibuka dan dibaca saat mode pesawat / offline, serta kontras tinggi di Light & Dark Mode.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-5.md.
```

---

## Prompt T25 — Fitur Verified Review (UI + RLS)
**Pastikan di branch kamu:** `git checkout anggota-5-alit && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.6), docs/SRS.md (FR-25), docs/SDD.md (Tabel reviews & RLS), dan docs/UI_UX_FLOW.md.
Saya Anggota 5 (I Ketut Alit Junaedi Wardana). Kerjakan task T25 (FR-25) HANYA di lib/features/orders_collection/.

Yang wajib dibuat di T25:
1. lib/features/orders_collection/data/review_repository.dart:
   - hasReviewedOrder(orderId) dan submitReview({required String artworkId, required String orderId, required String buyerId, required int rating, required String comment}) yang melakukan insert ke tabel `reviews` (rating 1-5, comment minimal 5 karakter).
2. lib/features/orders_collection/presentation/providers/review_provider.dart (ChangeNotifier).
3. lib/features/orders_collection/presentation/widgets/verified_review_section.dart:
   - Dipicu lewat showRupakaSheet dari tombol "Beri Ulasan" pada item di CollectionScreen (hanya tampil untuk order berstatus 'approved' yang belum pernah diulas; jika sudah diulas tampilkan badge "Sudah Diulas").
   - Menyediakan pemilih bintang 1-5 (target sentuh 48dp), input komentar dengan validasi >= 5 karakter, tombol RupakaButton, dan feedback showRupakaSnackBar setelah sukses.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-5.md.
```

---

## Prompt Cek Akhir Sebelum Pull Request
```text
Audit seluruh file di lib/features/orders_collection/ terhadap AGENTS.md dan docs/UI_UX_FLOW.md:
1. Tidak ada pemanggilan Supabase langsung dari Screen/Widget; persetujuan & penolakan WAJIB lewat RPC approve_rupaka_order & reject_rupaka_order.
2. Unduh file asli memakai RLS artwork_assets + Signed URL 60 detik; sertifikat offline memakai key 'rupaka_offline_certs_v1'.
3. Tidak ada warna hex hardcode (aman di Light & Dark Mode) dan memakai Shared UI Kit.
4. Jalankan `flutter analyze` hingga 0 error/warning, lalu buatkan entri log untuk docs/ai-log/anggota-5.md.
```
