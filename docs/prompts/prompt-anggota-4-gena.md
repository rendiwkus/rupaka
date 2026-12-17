# Panduan Prompt Vibe Coding — Anggota 4

- **Nama:** Gena Anggarani (`2415051038`)
- **Branch Tetap:** `anggota-4-gena`
- **Peran:** Detail Karya Watermark Diagonal, Ringkasan Lisensi, Klaim Gratis + Traktir QRIS, Checkout QRIS & Notifikasi Lokal
- **Folder Kepemilikan:** `lib/features/detail_checkout/`
- **Task:** `T16` – `T20` (`FR-16` – `FR-20`)
- **Log AI:** `docs/ai-log/anggota-4.md`

> **Langkah Pertama Sebelum Mulai (Wajib):**
> ```bash
> git fetch origin
> git checkout anggota-4-gena
> git pull origin main
> ```
> Fondasi `T01`–`T03` sudah ada di `main`! **Instruksi Wajib ke AI:** Selalu baca dulu file aktual di `lib/models/`, `lib/core/theme/app_colors.dart` (`context.rupakaColors`), `lib/core/services/media_picker_service.dart`, `lib/core/services/local_notification_service.dart`, `lib/core/widgets/`, dan `lib/core/router/app_router.dart` sebelum menulis kode agar 100% cocok dengan kontrak proyek.

---

## Prompt T16 — Detail Karya & Watermark Diagonal + Lightbox Zoom
**Pastikan di branch kamu:** `git checkout anggota-4-gena && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.4), docs/SRS.md (FR-16), docs/SDD.md, dan docs/UI_UX_FLOW.md (Bagian 4 & 5).
Gunakan prinsip ponytail (minimal & bersih). Saya Anggota 4 (Gena Anggarani - 2415051038).
Kerjakan task T16 (FR-16) HANYA di folder lib/features/detail_checkout/ dengan pola Screen -> Provider -> Repository.

Yang wajib dibuat di T16:
1. lib/features/detail_checkout/data/detail_checkout_repository.dart:
   - fetchArtworkDetail(artworkId): ambil detail `artworks` + `profiles` kreator (termasuk qris_image_url) + Signed URL pratinjau & QRIS.
   - fetchUserOrderStatus(artworkId, buyerId): cek apakah pengguna login sudah punya order (pending/approved/rejected) untuk karya ini.
   - fetchArtworkReviews(artworkId): ambil daftar `reviews` + nama pembeli.
2. lib/features/detail_checkout/presentation/providers/artwork_detail_provider.dart (ChangeNotifier).
3. lib/features/detail_checkout/presentation/widgets/watermark_preview.dart & presentation/screens/artwork_detail_screen.dart:
   - Tampilkan pratinjau dalam Hero(tag: 'artwork-${artwork.id}'). Jika artwork.licenseType != 'personal' DAN pengguna bukan creator_id DAN belum memiliki order berstatus 'approved', WAJIB lapisi dengan WatermarkOverlay diagonal ("RUPAKA • PREVIEW") dari lib/core/widgets/.
   - Tap pratinjau membuka showRupakaImageLightbox (InteractiveViewer pinch-to-zoom, tetap mempertahankan watermark untuk karya berbayar yang belum dimiliki).
   - Sticky bottom CTA bar menyesuaikan status: milik sendiri -> "Ini karya Anda"; sudah approved -> "Sudah Dimiliki — Buka Koleksi"; pending -> "Menunggu Verifikasi Kreator"; sold_out -> tombol nonaktif "Sold Out"; active personal -> "Klaim Gratis (Rp 0)"; active berbayar -> "Beli Lisensi via QRIS".
   - Tangani state Loading (DetailSkeleton), Error (RupakaErrorView), dan pastikan mendukung Light & Dark Mode tanpa warna hex hardcode.

Jalankan `flutter analyze` hingga 0 error/warning dan buatkan ringkasan untuk docs/ai-log/anggota-4.md.
```

---

## Prompt T17 — Ringkasan Hak Lisensi & Daftar Verified Review
**Pastikan di branch kamu:** `git checkout anggota-4-gena && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.1), docs/SRS.md (FR-17), dan docs/UI_UX_FLOW.md.
Saya Anggota 4 (Gena Anggarani). Kerjakan task T17 (FR-17) HANYA di lib/features/detail_checkout/.

Yang wajib dibuat di T17:
1. Buat lib/features/detail_checkout/presentation/widgets/license_summary_card.dart:
   - Tampilkan daftar poin hak guna yang eksplisit sesuai licenseType ('personal', 'commercial', 'exclusive') dengan border 1px (tanpa nested card) dan ikon Material Icons (tanpa emoji).
2. Tampilkan seksi daftar ulasan pembeli terverifikasi (Verified Reviews) di ArtworkDetailScreen lengkap dengan bintang rating (1-5), nama pembeli, lencana "Pembeli Terverifikasi" (warna success), komentar, dan empty state ringkas jika belum ada ulasan.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-4.md.
```

---

## Prompt T18 — Alur Klaim Gratis (RPC) + Traktir QRIS + Rekomendasi Karya Berbayar
**Pastikan di branch kamu:** `git checkout anggota-4-gena && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.3), docs/SRS.md (FR-18), docs/SDD.md (RPC claim_free_artwork), dan docs/UI_UX_FLOW.md.
Saya Anggota 4 (Gena Anggarani). Kerjakan task T18 (FR-18) HANYA di lib/features/detail_checkout/.

Yang wajib dibuat di T18:
1. Di DetailCheckoutRepository:
   - Method claimFreeArtwork(artworkId): WAJIB memanggil RPC `claim_free_artwork(p_artwork_id: artworkId)` di Supabase (JANGAN insert langsung status 'approved' ke tabel orders!).
   - Method fetchCreatorPaidRecommendations(creatorId, excludeArtworkId): ambil maksimal 4 karya berbayar (license_type IN ('commercial', 'exclusive') dan status = 'active') milik kreator yang sama.
2. Buat lib/features/detail_checkout/presentation/widgets/traktir_qris_sheet.dart:
   - Menampilkan QRIS kreator dalam bingkai putih murni (#FFFFFF) + padding 12dp agar selalu terbaca scanner baik di Light maupun Dark Mode.
3. Saat tombol "Klaim Gratis" di ArtworkDetailScreen berhasil:
   - Buka Modal Bottom Sheet (showRupakaSheet) menampilkan:
     a. Kode Lisensi RPK-YYYY-XXXXXX dalam font JetBrains Mono + tombol "Salin" dengan animasi umpan balik (Salin -> Disalin + HapticFeedback + showRupakaSnackBar).
     b. Tombol sukarela "Traktir Kreator (QRIS)" (tampil jika kreator punya qris_image_url) yang membuka TraktirQrisSheet.
     c. Carousel horizontal rekomendasi karya berbayar milik kreator tersebut (maks 4 item).

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-4.md.
```

---

## Prompt T19 — Layar Checkout QRIS & Unggah Bukti Transfer
**Pastikan di branch kamu:** `git checkout anggota-4-gena && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md (Bagian 4.4), docs/SRS.md (FR-19 & Edge Cases), docs/SDD.md, dan docs/UI_UX_FLOW.md.
Saya Anggota 4 (Gena Anggarani). Kerjakan task T19 (FR-19) HANYA di lib/features/detail_checkout/.

Yang wajib dibuat di T19:
1. Di DetailCheckoutRepository:
   - Method submitPaidOrder({required ArtworkModel artwork, required File proofImage}): upload bukti bayar (<= 5MB) ke bucket 'rupaka-media' path 'payment-proofs/{orderId}/{fileName}', lalu insert baris ke tabel `orders` dengan status = 'pending', amount = artwork.price, payment_proof_url = storagePath.
2. Buat lib/features/detail_checkout/presentation/providers/checkout_provider.dart (ChangeNotifier).
3. Buat lib/features/detail_checkout/presentation/screens/checkout_qris_screen.dart:
   - Validasi awal: jika artwork.status != 'active' -> blokir checkout; jika kreator belum punya qris_image_url -> tampilkan pesan jelas "Kreator belum melengkapi QRIS pembayaran" dan nonaktifkan submit.
   - Tampilkan ringkasan karya, nominal harga (JetBrains Mono), gambar QRIS kreator dalam bingkai putih #FFFFFF (bisa diperbesar via showRupakaImageLightbox), dan area unggah bukti transfer via MediaPickerService.pickImage (Kamera/Galeri via showRupakaSheet).
   - Tombol "Kirim Bukti Pembayaran" memakai RupakaButton (disabled saat belum pilih bukti atau sedang upload). Setelah sukses, tampilkan showRupakaSnackBar dan perbarui status detail karya menjadi Menunggu Verifikasi.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-4.md.
```

---

## Prompt T20 — Integrasi Notifikasi Lokal Pengingat Transaksi
**Pastikan di branch kamu:** `git checkout anggota-4-gena && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-20 & Matriks Izin Android 13+), dan docs/SDD.md.
Saya Anggota 4 (Gena Anggarani). Kerjakan task T20 (FR-20) HANYA di lib/features/detail_checkout/.

Yang wajib dibuat di T20:
1. Integrasikan LocalNotificationService (dari lib/core/services/local_notification_service.dart) pada 2 momen sukses:
   - Setelah Klaim Gratis berhasil (ArtworkDetailProvider): minta izin POST_NOTIFICATIONS jika perlu, lalu tampilkan notifikasi lokal dengan judul "Klaim Karya Berhasil" dan isi berisi judul karya + Kode Lisensi RPK-YYYY-XXXXXX.
   - Setelah Kirim Bukti Transfer QRIS berhasil (CheckoutProvider): tampilkan notifikasi lokal dengan judul "Bukti Pembayaran Terkirim" dan isi pengingat bahwa pesanan menunggu verifikasi kreator.
2. Pastikan jika izin notifikasi ditolak pengguna di Android 13+, alur klaim/checkout tetap berhasil tanpa crash.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-4.md.
```

---

## Prompt Cek Akhir Sebelum Pull Request
```text
Audit seluruh file di lib/features/detail_checkout/ terhadap AGENTS.md dan docs/UI_UX_FLOW.md:
1. Tidak ada pemanggilan Supabase langsung dari Screen/Widget; klaim gratis WAJIB via RPC claim_free_artwork.
2. Watermark diagonal tampil untuk karya berbayar yang belum dimiliki; bingkai QRIS selalu putih (#FFFFFF) di Light & Dark Mode.
3. Tidak ada warna hex hardcode lain, tidak ada nested cards, dan memakai Shared UI Kit.
4. Jalankan `flutter analyze` hingga 0 error/warning, lalu buatkan entri log untuk docs/ai-log/anggota-4.md.
```
