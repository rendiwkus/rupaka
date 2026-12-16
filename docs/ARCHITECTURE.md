# ARCHITECTURE.md — Arsitektur Teknis Rupaka

Dokumen ini mendefinisikan arsitektur kode, skema 5 tabel PostgreSQL Supabase, kebijakan *Row Level Security* (RLS), dan struktur *Storage Bucket* agar seluruh 5 modul terintegrasi tanpa konflik.

---

## 1. Arsitektur Berlapis (Wajib di Seluruh Modul)

```text
Screen (UI / Widget)
   ↓ memanggil method & mendengarkan state (context.watch / Consumer)
Provider (ChangeNotifier)
   ↓ mengelola state (isLoading, errorMessage, data) & memanggil Repository
Repository (Data Layer)
   ↓ mengakses Supabase (Auth, PostgREST, Storage) & Local Services
```

### Aturan Ketat
- `Screen` dan `Widget` **dilarang** mengimpor `supabase_flutter` untuk query/mutasi langsung.
- `Repository` mengembalikan model Dart yang sudah ter-parse dari `lib/models/` (bukan `Map<String, dynamic>` mentah ke UI).
- `Provider` menangani `try/catch` dan mengubah error menjadi pesan Bahasa Indonesia yang ramah pengguna.

---

## 2. Skema 5 Tabel PostgreSQL (Supabase)

### 2.1. `profiles`
| Kolom | Tipe | Constraint | Keterangan |
|---|---|---|---|
| `id` | `uuid` | PK, FK → `auth.users(id)` ON DELETE CASCADE | ID pengguna |
| `full_name` | `text` | NOT NULL | Nama tampilan |
| `username` | `text` | UNIQUE, NOT NULL | Handle unik kreator |
| `bio` | `text` | DEFAULT `''` | Bio singkat |
| `avatar_url` | `text` | NULL | URL foto profil |
| `qris_image_url` | `text` | NULL | URL gambar QRIS kreator |
| `city` | `text` | NULL | Kota domisili |
| `latitude` | `double precision` | NULL | Koordinat GPS |
| `longitude` | `double precision` | NULL | Koordinat GPS |
| `created_at` | `timestamptz` | DEFAULT `now()` | Waktu dibuat |
| `updated_at` | `timestamptz` | DEFAULT `now()` | Waktu diubah |

### 2.2. `artworks` (Katalog Publik)
| Kolom | Tipe | Constraint | Keterangan |
|---|---|---|---|
| `id` | `uuid` | PK, DEFAULT `gen_random_uuid()` | ID karya |
| `creator_id` | `uuid` | NOT NULL, FK → `profiles(id)` ON DELETE CASCADE | Pemilik karya |
| `title` | `text` | NOT NULL | Judul karya |
| `description` | `text` | NOT NULL | Deskripsi karya |
| `category` | `text` | CHECK (`ilustrasi`, `template`, `fotografi`, `preset`, `ebook`) | Kategori |
| `license_type` | `text` | CHECK (`personal`, `commercial`, `exclusive`) | Tingkat lisensi |
| `price` | `integer` | NOT NULL, CHECK (`price >= 0`) | `0` untuk `personal`, `> 0` untuk berbayar |
| `preview_url` | `text` | NOT NULL | URL pratinjau publik |
| `status` | `text` | DEFAULT `'active'`, CHECK (`active`, `sold_out`, `archived`) | Status karya |
| `city` | `text` | NULL | Kota saat publish |
| `latitude` | `double precision` | NULL | Koordinat GPS saat publish |
| `longitude` | `double precision` | NULL | Koordinat GPS saat publish |
| `created_at` | `timestamptz` | DEFAULT `now()` | Waktu publish |
| `updated_at` | `timestamptz` | DEFAULT `now()` | Waktu diubah |

### 2.3. `artwork_assets` (File Asli — Dikunci RLS)
| Kolom | Tipe | Constraint | Keterangan |
|---|---|---|---|
| `id` | `uuid` | PK, DEFAULT `gen_random_uuid()` | ID aset |
| `artwork_id` | `uuid` | UNIQUE, NOT NULL, FK → `artworks(id)` ON DELETE CASCADE | Relasi 1-ke-1 ke karya |
| `file_url` | `text` | NOT NULL | Path/URL file asli di `rupaka-media/assets/` |
| `file_name` | `text` | NOT NULL | Nama file asli |
| `file_size_bytes` | `bigint` | DEFAULT `0` | Ukuran file |
| `created_at` | `timestamptz` | DEFAULT `now()` | Waktu dibuat |

### 2.4. `orders` (Klaim Gratis & Pembelian Berbayar)
| Kolom | Tipe | Constraint | Keterangan |
|---|---|---|---|
| `id` | `uuid` | PK, DEFAULT `gen_random_uuid()` | ID pesanan |
| `artwork_id` | `uuid` | NOT NULL, FK → `artworks(id)` ON DELETE CASCADE | Karya yang diklaim/dibeli |
| `buyer_id` | `uuid` | NOT NULL, FK → `profiles(id)` ON DELETE CASCADE | Pembeli/penikmat |
| `creator_id` | `uuid` | NOT NULL, FK → `profiles(id)` ON DELETE CASCADE | Kreator pemilik karya |
| `amount` | `integer` | NOT NULL, CHECK (`amount >= 0`) | Nominal (`0` untuk gratis) |
| `payment_proof_url` | `text` | NULL | Wajib diisi jika `amount > 0` |
| `status` | `text` | DEFAULT `'pending'`, CHECK (`pending`, `approved`, `rejected`) | Status verifikasi |
| `rejection_reason` | `text` | NULL | Wajib diisi jika `status = 'rejected'` |
| `license_code` | `text` | UNIQUE, NULL | Format `RPK-YYYY-XXXXXX`, terisi saat `approved` |
| `created_at` | `timestamptz` | DEFAULT `now()` | Waktu transaksi |
| `verified_at` | `timestamptz` | NULL | Waktu disetujui/ditolak |

### 2.5. `reviews` (Verified Review)
| Kolom | Tipe | Constraint | Keterangan |
|---|---|---|---|
| `id` | `uuid` | PK, DEFAULT `gen_random_uuid()` | ID ulasan |
| `artwork_id` | `uuid` | NOT NULL, FK → `artworks(id)` ON DELETE CASCADE | Karya yang diulas |
| `order_id` | `uuid` | UNIQUE, NOT NULL, FK → `orders(id)` ON DELETE CASCADE | 1 ulasan per transaksi |
| `buyer_id` | `uuid` | NOT NULL, FK → `profiles(id)` ON DELETE CASCADE | Penulis ulasan |
| `rating` | `smallint` | NOT NULL, CHECK (`rating BETWEEN 1 AND 5`) | Nilai 1–5 |
| `comment` | `text` | NOT NULL | Isi ulasan |
| `created_at` | `timestamptz` | DEFAULT `now()` | Waktu ulasan |

---

## 3. Ringkasan Kebijakan RLS (Row Level Security)

Semua 5 tabel **wajib** mengaktifkan `ALTER TABLE ... ENABLE ROW LEVEL SECURITY;`:

1. **`profiles`:**
   - `SELECT`: publik (semua pengguna terautentikasi/anon dapat melihat profil kreator).
   - `INSERT` / `UPDATE`: hanya `auth.uid() = id`.
2. **`artworks`:**
   - `SELECT`: publik untuk `status IN ('active', 'sold_out')`, atau `auth.uid() = creator_id` (untuk melihat `archived` milik sendiri).
   - `INSERT` / `UPDATE` / `DELETE`: hanya `auth.uid() = creator_id`.
3. **`artwork_assets` (Kunci Keamanan Utama):**
   - `SELECT`: **hanya** jika `auth.uid()` adalah `creator_id` dari `artworks` terkait **ATAU** terdapat baris di `orders` dengan `orders.artwork_id = artwork_assets.artwork_id`, `orders.buyer_id = auth.uid()`, dan `orders.status = 'approved'`.
   - `INSERT` / `UPDATE`: hanya `creator_id` dari `artworks` terkait.
4. **`orders`:**
   - `SELECT`: hanya `auth.uid() = buyer_id` atau `auth.uid() = creator_id`.
   - `INSERT`: hanya `auth.uid() = buyer_id` (dan `buyer_id <> creator_id`).
   - `UPDATE`: hanya `auth.uid() = creator_id` (untuk verifikasi `approved`/`rejected`).
5. **`reviews` (Verified Review):**
   - `SELECT`: publik.
   - `INSERT`: hanya jika `auth.uid() = buyer_id` **DAN** `order_id` merujuk pada baris `orders` milik `auth.uid()` dengan `status = 'approved'` untuk `artwork_id` yang sama.

---

## 4. Storage Bucket `rupaka-media`

| Prefix Path | Akses Baca | Akses Tulis |
|---|---|---|
| `avatars/{user_id}/` | Publik | Pemilik (`auth.uid() = user_id`) |
| `qris/{user_id}/` | Publik | Pemilik (`auth.uid() = user_id`) |
| `previews/{artwork_id}/` | Publik | Kreator pemilik karya |
| `assets/{artwork_id}/` | Privat (Signed URL setelah lolos RLS `artwork_assets`) | Kreator pemilik karya |
| `payment-proofs/{order_id}/` | Pembeli & Kreator terkait | Pembeli (`auth.uid() = buyer_id`) |

---

## 5. Konfigurasi Kredensial (`env.json`)

Jalankan aplikasi dengan:
```bash
flutter run --dart-define-from-file=env.json
```
Dan build rilis APK dengan:
```bash
flutter build apk --release --dart-define-from-file=env.json
```
File `env.json` **wajib diabaikan oleh `.gitignore`**; salin dari `env.example.json` di perangkat masing-masing.
