# Panduan Prompt Vibe Coding — Anggota 2

- **Nama:** Kadek Brilianta Prawira Arta (`2415052013`)
- **Branch Tetap:** `anggota-2-brilianta`
- **Peran:** Galeri Explore, Pencarian, Filter Kategori/Lisensi, GPS Kreator Terdekat & Cache Offline
- **Folder Kepemilikan:** `lib/features/explore/`
- **Task:** `T06` – `T10` (`FR-06` – `FR-10`)
- **Log AI:** `docs/ai-log/anggota-2.md`

> **Langkah Pertama Sebelum Mulai (Wajib):**
> ```bash
> git fetch origin
> git checkout anggota-2-brilianta
> git pull origin main
> ```
> Fondasi `T01`–`T03` sudah ada di `main`! **Instruksi Wajib ke AI:** Selalu baca dulu file aktual di `lib/models/`, `lib/core/theme/app_colors.dart` (`context.rupakaColors`), `lib/core/services/location_service.dart`, `lib/core/widgets/`, dan `lib/core/router/app_router.dart` sebelum menulis kode agar 100% cocok dengan kontrak proyek.

---

## Prompt T06 — Explore Repository & Provider
**Pastikan di branch kamu:** `git checkout anggota-2-brilianta && git pull origin main`

```text
Baca AGENTS.md, docs/PRD.md, docs/SRS.md (FR-06), docs/SDD.md, dan docs/TASKS.md.
Gunakan prinsip ponytail (minimal & bersih). Saya Anggota 2 (I Kadek Brilianta Prawira Arta - 2415052013).
Kerjakan task T06 (FR-06) HANYA di dalam folder lib/features/explore/ dengan pola wajib Screen -> Provider -> Repository.

Yang wajib dibuat di T06:
1. lib/features/explore/data/explore_repository.dart:
   - Method fetchArtworks() yang mengambil daftar karya dari tabel `artworks` dengan status IN ('active', 'sold_out'), join ke `profiles` (full_name, username, avatar_url, city), urut created_at DESC.
   - Generate Signed URL sementara untuk preview_url dari bucket privat `rupaka-media` agar siap ditampilkan oleh cached_network_image.
   - Kembalikan List<ArtworkModel> (gunakan model dari lib/models/, bukan Map mentah).
2. lib/features/explore/presentation/providers/explore_provider.dart (ChangeNotifier):
   - State: isLoading, isRefreshing, errorMessage (Bahasa Indonesia), artworks, filteredArtworks.
   - Method loadArtworks({bool refresh = false}) dengan penanganan try/catch yang bersih.

Jalankan `flutter analyze` hingga 0 error/warning, lalu buatkan ringkasan untuk docs/ai-log/anggota-2.md.
```

---

## Prompt T07 — UI Grid Galeri Explore & ArtworkCard
**Pastikan di branch kamu:** `git checkout anggota-2-brilianta && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-07), dan docs/UI_UX_FLOW.md (Bagian 2, 4, 5, 6).
Saya Anggota 2 (I Kadek Brilianta Prawira Arta). Kerjakan task T07 (FR-07) HANYA di lib/features/explore/.

Yang wajib dibuat di T07:
1. lib/features/explore/presentation/widgets/artwork_card.dart:
   - Kartu border 1px (elevation 0, tanpa nested card), aspek rasio gambar 4:3 menggunakan cached_network_image dengan fadeInDuration 200ms dan Hero(tag: 'artwork-${artwork.id}').
   - Tampilkan LicenseBadge (dari lib/core/widgets/), judul maks 2 baris + ellipsis (Space Grotesk), nama kreator & kota/jarak, harga dalam JetBrains Mono ("Gratis" hijau atau "Rp ..."), serta overlay pill "SOLD OUT" jika artwork.status == 'sold_out'.
   - Staggered entrance animation halus (35-45ms/item, hormati MediaQuery.disableAnimationsOf(context)).
2. lib/features/explore/presentation/screens/explore_screen.dart:
   - Grid 2 kolom responsif dengan RefreshIndicator (pull-to-refresh).
   - Tangani 4 state wajib memakai Shared UI Kit di lib/core/widgets/: Loading -> ExploreGridSkeleton (bukan CircularProgressIndicator polos), Empty -> RupakaEmptyState, Error -> RupakaErrorView (tombol Coba Lagi), dan siapkan slot OfflineBanner di atas.
   - Tap kartu menavigasi ke halaman detail karya lewat AppRouter (mengirim artworkId).
   - Semua warna wajib lewat Theme.of(context) / AppColors agar mulus di Light Mode & Dark Mode.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-2.md.
```

---

## Prompt T08 — Pencarian Real-Time & Filter Kategori/Lisensi
**Pastikan di branch kamu:** `git checkout anggota-2-brilianta && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-08), dan docs/UI_UX_FLOW.md.
Saya Anggota 2 (I Kadek Brilianta Prawira Arta). Kerjakan task T08 (FR-08) HANYA di lib/features/explore/.

Yang wajib dibuat di T08:
1. Tambahkan state searchQuery, selectedCategory (Semua, ilustrasi, template, fotografi, preset, ebook), dan selectedLicense (Semua, personal, commercial, exclusive) beserta method filter & resetFilters() di ExploreProvider.
2. Buat lib/features/explore/presentation/widgets/filter_bar.dart:
   - Kolom pencarian (minHeight: 48) dengan debounce 350ms (mencocokkan judul & deskripsi case-insensitive) + tombol clear.
   - Baris horizontal chip kategori + chip/dropdown jenis lisensi dengan target sentuh nyaman dan transisi warna halus di Light & Dark Mode.
3. Jika hasil filter kosong, tampilkan RupakaEmptyState dengan tombol "Reset Filter" yang langsung mengembalikan semua karya.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-2.md.
```

---

## Prompt T09 — Filter "Kreator Terdekat" via GPS (Haversine)
**Pastikan di branch kamu:** `git checkout anggota-2-brilianta && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-09 & Edge Cases), dan docs/SDD.md (Bagian 8 — Rumus Haversine).
Saya Anggota 2 (I Kadek Brilianta Prawira Arta). Kerjakan task T09 (FR-09) HANYA di lib/features/explore/.

Yang wajib dibuat di T09:
1. Buat chip toggle "Terdekat" (nearby_creator_chip.dart) pada FilterBar di ExploreScreen.
2. Saat pengguna mengaktifkan "Terdekat", panggil LocationService dari lib/core/services/location_service.dart untuk meminta izin GPS dan mengambil posisi pengguna.
3. Hitung jarak Haversine (km) antara posisi pengguna dan (artwork.latitude, artwork.longitude) pada karya yang memiliki koordinat, urutkan dari terdekat, dan tampilkan label jarak pada ArtworkCard (format: "< 1 km", "2,4 km", atau "120 km").
4. Penanganan edge case wajib: jika izin GPS ditolak atau layanan lokasi mati, aplikasi TIDAK boleh crash — kembalikan toggle ke non-aktif, tampilkan showRupakaSnackBar dengan pesan ramah, dan daftar karya tetap tampil normal.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-2.md.
```

---

## Prompt T10 — Cache Offline Galeri Explore (`shared_preferences`)
**Pastikan di branch kamu:** `git checkout anggota-2-brilianta && git pull origin main`

```text
Baca AGENTS.md, docs/SRS.md (FR-10 & NFR-04), dan docs/SDD.md (Bagian 7 — Skema Penyimpanan Lokal).
Saya Anggota 2 (I Kadek Brilianta Prawira Arta). Kerjakan task T10 (FR-10) HANYA di lib/features/explore/.

Yang wajib dibuat di T10:
1. Buat lib/features/explore/data/explore_cache_service.dart menggunakan shared_preferences dengan key tetap 'rupaka_explore_cache_v1'.
   - Simpan maksimal 50 item ArtworkModel terakhir dalam format JSON { "updatedAt": ISO8601, "items": [...] } setiap kali fetch dari Supabase sukses.
   - Sediakan method loadCachedArtworks() untuk membaca data terakhir saat offline.
2. Integrasikan ke ExploreProvider & ExploreScreen:
   - Jika fetch Supabase gagal karena tidak ada koneksi internet dan cache tersedia, muat data dari cache, set isOffline = true, dan tampilkan OfflineBanner (dari lib/core/widgets/) di bagian atas ExploreScreen.
   - Jika sedang offline dan belum ada cache sama sekali, tampilkan RupakaErrorView dengan tombol "Coba Lagi".
   - Pastikan pencarian & filter kategori/lisensi tetap berfungsi pada data cache offline.

Jalankan `flutter analyze` dan buatkan ringkasan untuk docs/ai-log/anggota-2.md.
```

---

## Prompt Cek Akhir Sebelum Pull Request
```text
Audit seluruh file di lib/features/explore/ terhadap AGENTS.md dan docs/UI_UX_FLOW.md:
1. Tidak ada pemanggilan Supabase langsung dari Screen/Widget.
2. Tidak ada warna hex hardcode (aman di Light Mode & Dark Mode).
3. Semua 4 state (ExploreGridSkeleton, Empty, Error + Coba Lagi, OfflineBanner) bekerja dengan benar.
4. Jalankan `flutter analyze` hingga 0 error/warning, lalu buatkan entri log untuk docs/ai-log/anggota-2.md.
```
