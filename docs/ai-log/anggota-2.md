# AI Collaboration Log — Anggota 2

- **Nama:** Kadek Brilianta Prawira Arta
- **NIM:** `2415052013`
- **Peran:** Explore, Pencarian, Filter Kategori/Lisensi, GPS Terdekat & Cache Offline
- **Daftar Task:** T06–T10
- **Folder Kepemilikan:** `lib/features/explore/`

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

### [2026-12-17] — T06
- **Tujuan:** Mengimplementasikan `ExploreRepository` (query katalog publik `artworks` berstatus `active`/`sold_out` + join `profiles` + generate Signed URL pratinjau dari bucket privat `rupaka-media`) dan `ExploreProvider` (`ChangeNotifier`) dengan dukungan 4 state utama (`loading`, `empty`, `error`, `data`) serta `loadArtworks({bool refresh = false})`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/prompts/prompt-anggota-2-brilianta.md`, `docs/PRD.md`, `docs/SRS.md` (`FR-06`), `docs/SDD.md`, `docs/ARCHITECTURE.md`, `docs/UI_UX_FLOW.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:**
  > Baca terlebih dahulu AGENTS.md, docs/prompts/prompt-anggota-2-brilianta.md, docs/PRD.md, docs/SRS.md, docs/SDD.md, docs/ARCHITECTURE.md, docs/UI_UX_FLOW.md, dan docs/TASKS.md. Periksa juga fondasi T01 yang sudah ada di pubspec.yaml, lib/core/, lib/models/, lib/main.dart, dan supabase/migrations/. Kerjakan HANYA task T06 (Anggota 2) sesuai spesifikasi terbaru pada docs/prompts/prompt-anggota-2-brilianta.md dan docs/TASKS.md.
- **File yang Dibuat / Diubah:**
  - `lib/features/explore/data/explore_repository.dart` (baru)
  - `lib/features/explore/presentation/providers/explore_provider.dart` (baru)
  - `test/unit/explore_provider_test.dart` (baru)
  - `docs/ai-log/anggota-2.md` (diubah — catatan sesi T06)
- **Verifikasi:** ...
- **Catatan / Koreksi Manual:** ...


---

### [2026-12-17] — T07
- **Tujuan:** Mengimplementasikan UI Grid Galeri Explore (`ExploreScreen`) dan komponen `ArtworkCard` (rasio pratinjau 4:3, `cached_network_image`, `Hero`, `LicenseBadge`, harga `JetBrains Mono`, overlay `SOLD OUT`, animasi stagger halus, 4 state UI + pull-to-refresh) serta menyambungkan tab Explore di `MainShellScreen`.
- **Dokumen Acuan:** `AGENTS.md`, `docs/prompts/prompt-anggota-2-brilianta.md`, `docs/UI_UX_FLOW.md`, `docs/SDD.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:**
  > Baca AGENTS.md, docs/prompts/prompt-anggota-2-brilianta.md, docs/UI_UX_FLOW.md, docs/SDD.md, dan docs/TASKS.md. Cek komponen/tema bersama yang sudah tersedia di lib/core/ sebelum menulis UI. Kerjakan HANYA task T07 (Anggota 2) di folder lib/features/explore/. Bangun ExploreScreen sesuai desain terbaru (kartu karya, badge Gratis/Berbayar, jenis lisensi, kota kreator, status Sold Out, navigasi ke detail karya), gunakan Theme.of(context) & shared widget dari lib/core/, tangani 4 kondisi UI, dan sambungkan ke shell navigasi utama jika tab Explore masih placeholder.
- **File yang Dibuat / Diubah:**
  - `lib/features/explore/presentation/widgets/artwork_card.dart` (baru)
  - `lib/features/explore/presentation/screens/explore_screen.dart` (baru)
  - `lib/core/router/main_shell_screen.dart` (diubah — sambungkan tab Explore ke `ExploreScreen`)
  - `test/widget/explore_screen_test.dart` (baru)
  - `docs/ai-log/anggota-2.md` (diubah — catatan sesi T07)
- **Verifikasi:** ...
- **Catatan / Koreksi Manual:** ...


---

### [2026-12-17] — T08
- **Tujuan:** Mengimplementasikan pencarian judul/deskripsi karya dengan debounce 350ms serta kombinasi filter kategori (Semua + 5 kategori), harga (`Semua Harga` / `Gratis` / `Berbayar`), dan jenis lisensi (`Semua Lisensi` / `Personal` / `Komersial` / `Eksklusif`) lengkap dengan tombol `Reset Filter` saat hasil kosong.
- **Dokumen Acuan:** `AGENTS.md`, `docs/prompts/prompt-anggota-2-brilianta.md`, `docs/SRS.md` (`FR-08`), `docs/UI_UX_FLOW.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:**
  > Baca AGENTS.md, docs/prompts/prompt-anggota-2-brilianta.md, docs/SRS.md, docs/UI_UX_FLOW.md, dan docs/TASKS.md. Kerjakan HANYA task T08 (Anggota 2) di folder lib/features/explore/. Implementasikan pencarian judul karya dengan debounce serta kombinasi filter kategori, harga (Semua / Gratis / Berbayar), dan jenis lisensi, sediakan tombol reset filter saat kosong, pastikan rapi di Light/Dark Mode, dan append log ke docs/ai-log/anggota-2.md.
- **File yang Dibuat / Diubah:**
  - `lib/features/explore/presentation/providers/explore_provider.dart` (diubah — tambah `ExplorePriceFilter`, state `searchQuery`/`selectedCategory`/`selectedLicense`/`selectedPriceFilter`, debounce 350ms, `_applyFilters()`, `resetFilters()`)
  - `lib/features/explore/presentation/widgets/filter_bar.dart` (baru — search bar + clear button, chip kategori, chip harga, dan chip lisensi adaptif Light/Dark Mode)
  - `lib/features/explore/presentation/screens/explore_screen.dart` (diubah — integrasi `FilterBar` dan `RupakaEmptyState` dengan tombol `Reset Filter` saat filter aktif kosong)
  - `test/unit/explore_provider_test.dart` (diubah — tambah unit test debounce & kombinasi filter/reset)
  - `test/widget/explore_screen_test.dart` (diubah — tambah widget test pencarian debounce + tombol `Reset Filter`)
  - `docs/ai-log/anggota-2.md` (diubah — catatan sesi T08)
- **Verifikasi:** ...
- **Catatan / Koreksi Manual:** ...


---

### [2026-12-17] — T09
- **Tujuan:** Mengintegrasikan `LocationService` (`geolocator`) pada fitur filter **"Kreator Terdekat"** dengan perhitungan jarak Haversine (km), pengurutan dari terdekat, tampilan label jarak di `ArtworkCard`, serta penanganan aman jika izin GPS ditolak (`denied`/`deniedForever`), layanan GPS mati, atau karya tidak memiliki koordinat.
- **Dokumen Acuan:** `AGENTS.md`, `docs/prompts/prompt-anggota-2-brilianta.md`, `docs/SRS.md` (`FR-09`), `docs/SDD.md` (Bagian 8 — Haversine), `docs/ARCHITECTURE.md`, `docs/TASKS.md`
- **Prompt / Instruksi ke AI:**
  > Baca AGENTS.md, docs/prompts/prompt-anggota-2-brilianta.md, docs/SRS.md, docs/ARCHITECTURE.md, dan docs/TASKS.md. Periksa apakah layanan lokasi (LocationService) sudah ada di lib/core/ dan gunakan itu jika tersedia. Kerjakan HANYA task T09 (Anggota 2) di folder lib/features/explore/. Integrasikan GPS (geolocator) dengan penanganan aman saat izin ditolak atau GPS mati, hitung jarak (km) ke koordinat kreator, tampilkan jarak di kartu karya, aktifkan pengurutan "Kreator Terdekat", pastikan aman jika karya tanpa koordinat, lalu append log ke docs/ai-log/anggota-2.md.
- **File yang Dibuat / Diubah:**
  - `lib/features/explore/presentation/providers/explore_provider.dart` (diubah — integrasi `LocationService`, tambah `NearbyFilterResult`, state `isNearbyEnabled`/`isLocating`, method `toggleNearbyFilter()`, pengurutan Haversine terdekat di `_applyFilters()`)
  - `lib/features/explore/presentation/widgets/nearby_creator_chip.dart` (baru — chip toggle "Terdekat" dengan spinner inline saat mendeteksi lokasi)
  - `lib/features/explore/presentation/screens/explore_screen.dart` (diubah — pasang `NearbyCreatorChip` pada `FilterBar.trailingFilter` & tampilkan `showRupakaSnackBar` + aksi `Pengaturan` bila izin ditolak permanen / GPS mati)
  - `test/unit/explore_provider_test.dart` (diubah — tambah unit test Haversine sorting, karya tanpa koordinat, dan fallback izin GPS ditolak)
  - `docs/ai-log/anggota-2.md` (diubah — catatan sesi T09)
- **Verifikasi:** ...
- **Catatan / Koreksi Manual:** ...
