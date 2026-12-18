import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/media_picker_service.dart';
import '../../../models/artwork_model.dart';

/// Berkas media berbasis memori (`Uint8List`) agar kompatibel di Android & Flutter Web.
class PublishMediaFile {
  const PublishMediaFile({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;

  int get sizeBytes => bytes.lengthInBytes;
}

/// Error validasi metadata atau aturan bisnis sebelum proses publish ke server.
class PublishValidationException implements Exception {
  const PublishValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

typedef PublishProgressCallback = void Function(
  double progress,
  String stepLabel,
);

/// Repository modul Publish: validasi media, upload biner ke `rupaka-media`,
/// penyimpanan ke tabel `artworks` + `artwork_assets` (dengan rollback), serta cek QRIS kreator.
class PublishRepository {
  const PublishRepository({SupabaseClient? client}) : _clientOverride = client;

  static const String stepUploadingPreview = '1/3 Mengunggah pratinjau...';
  static const String stepUploadingAsset = '2/3 Mengunggah file asli...';
  static const String stepSavingCatalog = '3/3 Menyimpan katalog...';
  static const int maxDescriptionLength = 5000;
  static const int maxArtworkPrice = 100000000;

  static final Random _secureRandom = Random.secure();

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? SupabaseConfig.client;

  /// Memvalidasi input, mengunggah pratinjau & file asli ke `rupaka-media`,
  /// lalu menyimpan ke `artworks` dan `artwork_assets`.
  /// Jika salah satu tahap gagal, baris `artworks` (jika sudah dibuat) dan berkas
  /// yang terlanjur terunggah di `rupaka-media` otomatis di-rollback.
  Future<ArtworkModel> publishArtwork({
    required String creatorId,
    required String title,
    required String description,
    required ArtworkCategory category,
    required LicenseType licenseType,
    required int price,
    required PublishMediaFile preview,
    required PublishMediaFile asset,
    String? city,
    double? latitude,
    double? longitude,
    PublishProgressCallback? onProgress,
  }) async {
    final trimmedCreatorId = creatorId.trim();
    if (trimmedCreatorId.isEmpty) {
      throw const PublishValidationException(
        'Sesi kreator tidak ditemukan. Silakan login kembali.',
      );
    }

    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 3 || trimmedTitle.length > 100) {
      throw const PublishValidationException(
        'Judul karya harus terdiri dari 3–100 karakter.',
      );
    }

    final trimmedDescription = description.trim();
    if (trimmedDescription.length < 10) {
      throw const PublishValidationException(
        'Deskripsi karya minimal 10 karakter.',
      );
    }
    if (trimmedDescription.length > maxDescriptionLength) {
      throw const PublishValidationException(
        'Deskripsi karya maksimal 5.000 karakter.',
      );
    }

    if (licenseType == LicenseType.personal && price != 0) {
      throw const PublishValidationException(
        'Karya dengan lisensi Personal wajib memiliki harga Rp 0.',
      );
    }
    if (licenseType.isPaid && price < AppConstants.minPaidArtworkPrice) {
      throw PublishValidationException(
        'Harga untuk lisensi ${licenseType.shortLabel} minimal Rp 1.000.',
      );
    }
    if (licenseType.isPaid && price > maxArtworkPrice) {
      throw const PublishValidationException(
        'Harga karya maksimal Rp 100.000.000.',
      );
    }

    if (preview.sizeBytes <= 0) {
      throw const MediaValidationException(
        'File pratinjau kosong atau tidak dapat dibaca.',
      );
    }
    final previewExt = MediaPickerService.validateImageFile(
      fileName: preview.fileName,
      sizeBytes: preview.sizeBytes,
    );

    if (asset.sizeBytes <= 0) {
      throw const MediaValidationException(
        'File asli karya kosong atau tidak dapat dibaca.',
      );
    }
    final assetExt = MediaPickerService.validateAssetFile(
      fileName: asset.fileName,
      sizeBytes: asset.sizeBytes,
    );

    final artworkId = _generateUuidV4();
    final previewStorageName = _sanitizeStorageFileName(
      preview.fileName,
      fallbackExt: previewExt,
    );
    final assetStorageName = _sanitizeStorageFileName(
      asset.fileName,
      fallbackExt: assetExt,
    );

    final previewPath =
        '${AppConstants.previewsFolder}/$artworkId/$previewStorageName';
    final assetPath =
        '${AppConstants.assetsFolder}/$artworkId/$assetStorageName';

    final storage = _client.storage.from(AppConstants.storageBucket);
    final uploadedPaths = <String>[];
    var artworkInserted = false;

    try {
      // Tahap 1: Upload pratinjau ke bucket 'rupaka-media'
      onProgress?.call(0.33, stepUploadingPreview);
      await storage.uploadBinary(
        previewPath,
        preview.bytes,
        fileOptions: FileOptions(
          upsert: false,
          contentType: _mimeTypeForExtension(previewExt),
        ),
      );
      uploadedPaths.add(previewPath);

      // Tahap 2: Upload file asli ke bucket 'rupaka-media'
      onProgress?.call(0.66, stepUploadingAsset);
      await storage.uploadBinary(
        assetPath,
        asset.bytes,
        fileOptions: FileOptions(
          upsert: false,
          contentType: _mimeTypeForExtension(assetExt),
        ),
      );
      uploadedPaths.add(assetPath);

      // Tahap 3: Insert ke `artworks` lalu `artwork_assets` (dengan rollback jika gagal)
      onProgress?.call(0.90, stepSavingCatalog);
      final trimmedCity = city?.trim();
      final normalizedCity =
          (trimmedCity == null || trimmedCity.isEmpty) ? null : trimmedCity;
      final hasValidCoords = latitude != null &&
          longitude != null &&
          latitude.isFinite &&
          longitude.isFinite;

      final insertedArtwork = await _client
          .from('artworks')
          .insert({
            'id': artworkId,
            'creator_id': trimmedCreatorId,
            'title': trimmedTitle,
            'description': trimmedDescription,
            'category': category.value,
            'license_type': licenseType.value,
            'price': price,
            'preview_url': previewPath,
            'status': ArtworkStatus.active.value,
            'city': normalizedCity,
            'latitude': hasValidCoords ? latitude : null,
            'longitude': hasValidCoords ? longitude : null,
          })
          .select()
          .single();
      artworkInserted = true;

      await _client.from('artwork_assets').insert({
        'artwork_id': artworkId,
        'file_url': assetPath,
        'file_name': asset.fileName.trim(),
        'file_size_bytes': asset.sizeBytes,
      });

      onProgress?.call(1.0, stepSavingCatalog);
      return ArtworkModel.fromJson(insertedArtwork);
    } catch (_) {
      // Hapus baris `artworks` dulu, lalu berkas Storage agar bebas orphan file (U04).
      if (artworkInserted) {
        try {
          await _client
              .from('artworks')
              .delete()
              .eq('id', artworkId)
              .eq('creator_id', trimmedCreatorId);
        } catch (_) {
          // Biarkan error utama yang dikembalikan ke caller.
        }
      }
      if (uploadedPaths.isNotEmpty) {
        try {
          await storage.remove(uploadedPaths);
        } catch (_) {
          // Biarkan error utama yang dikembalikan ke caller.
        }
      }
      rethrow;
    }
  }

  /// Mengecek apakah kreator sudah mengisi `qris_image_url` di tabel `profiles`.
  Future<bool> hasCreatorQris(String userId) async {
    final trimmedId = userId.trim();
    if (trimmedId.isEmpty) return false;

    final row = await _client
        .from('profiles')
        .select('qris_image_url')
        .eq('id', trimmedId)
        .maybeSingle();

    final qrisUrl = row?['qris_image_url'] as String?;
    return qrisUrl != null && qrisUrl.trim().isNotEmpty;
  }

  /// Mengambil seluruh karya milik [creatorId] (`active`, `sold_out`, dan `archived`)
  /// beserta Signed URL pratinjau untuk halaman Karyaku (FR-15).
  Future<List<ArtworkModel>> fetchMyArtworks(String creatorId) async {
    final trimmedCreatorId = creatorId.trim();
    if (trimmedCreatorId.isEmpty) {
      throw const PublishValidationException(
        'Sesi kreator tidak ditemukan. Silakan login kembali.',
      );
    }

    final rows = await _client
        .from('artworks')
        .select()
        .eq('creator_id', trimmedCreatorId)
        .order('created_at', ascending: false);

    final artworks = rows
        .map((row) => ArtworkModel.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return Future.wait(
      artworks.map((artwork) async {
        final signedUrl = await _createOptionalSignedUrl(artwork.previewUrl);
        return signedUrl == null
            ? artwork
            : artwork.copyWith(previewSignedUrl: signedUrl);
      }),
    );
  }

  /// Memperbarui judul, deskripsi, dan harga karya di Karyaku.
  /// Harga terkunci jika karya berstatus `sold_out` atau berlisensi `personal`.
  Future<ArtworkModel> updateArtworkMetadata(
    String id,
    String title,
    String description,
    int price,
  ) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const PublishValidationException('ID karya tidak valid.');
    }

    final trimmedTitle = title.trim();
    if (trimmedTitle.length < 3 || trimmedTitle.length > 100) {
      throw const PublishValidationException(
        'Judul karya harus terdiri dari 3–100 karakter.',
      );
    }

    final trimmedDescription = description.trim();
    if (trimmedDescription.length < 10) {
      throw const PublishValidationException(
        'Deskripsi karya minimal 10 karakter.',
      );
    }
    if (trimmedDescription.length > maxDescriptionLength) {
      throw const PublishValidationException(
        'Deskripsi karya maksimal 5.000 karakter.',
      );
    }

    final existingRow = await _client
        .from('artworks')
        .select()
        .eq('id', trimmedId)
        .single();
    final existing = ArtworkModel.fromJson(Map<String, dynamic>.from(existingRow));

    if (existing.isSoldOut && price != existing.price) {
      throw const PublishValidationException(
        'Harga karya berstatus Sold Out tidak dapat diubah.',
      );
    }

    if (!existing.isSoldOut) {
      if (existing.licenseEnum == LicenseType.personal && price != 0) {
        throw const PublishValidationException(
          'Karya dengan lisensi Personal wajib memiliki harga Rp 0.',
        );
      }
      if (existing.licenseEnum.isPaid &&
          price < AppConstants.minPaidArtworkPrice) {
        throw PublishValidationException(
          'Harga untuk lisensi ${existing.licenseEnum.shortLabel} minimal Rp 1.000.',
        );
      }
      if (existing.licenseEnum.isPaid && price > maxArtworkPrice) {
        throw const PublishValidationException(
          'Harga karya maksimal Rp 100.000.000.',
        );
      }
    }

    final payload = <String, dynamic>{
      'title': trimmedTitle,
      'description': trimmedDescription,
      if (!existing.isSoldOut) 'price': price,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    final updatedRow = await _client
        .from('artworks')
        .update(payload)
        .eq('id', trimmedId)
        .select()
        .single();

    final updated = ArtworkModel.fromJson(Map<String, dynamic>.from(updatedRow));
    final signedUrl = await _createOptionalSignedUrl(updated.previewUrl);
    return signedUrl == null
        ? updated
        : updated.copyWith(previewSignedUrl: signedUrl);
  }

  /// Mengubah status arsip karya (`active` <-> `archived`), nonaktif untuk `sold_out`.
  Future<ArtworkModel> toggleArchiveStatus(
    String id,
    ArtworkStatus newStatus,
  ) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const PublishValidationException('ID karya tidak valid.');
    }
    if (newStatus == ArtworkStatus.soldOut) {
      throw const PublishValidationException(
        'Status Sold Out hanya dapat diatur melalui verifikasi pesanan.',
      );
    }

    final existingRow = await _client
        .from('artworks')
        .select()
        .eq('id', trimmedId)
        .single();
    final existing = ArtworkModel.fromJson(Map<String, dynamic>.from(existingRow));

    if (existing.isSoldOut) {
      throw const PublishValidationException(
        'Karya berstatus Sold Out tidak dapat diarsipkan atau diaktifkan kembali.',
      );
    }

    final updatedRow = await _client
        .from('artworks')
        .update({
          'status': newStatus.value,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', trimmedId)
        .neq('status', ArtworkStatus.soldOut.value)
        .select()
        .single();

    final updated = ArtworkModel.fromJson(Map<String, dynamic>.from(updatedRow));
    final signedUrl = await _createOptionalSignedUrl(updated.previewUrl);
    return signedUrl == null
        ? updated
        : updated.copyWith(previewSignedUrl: signedUrl);
  }

  Future<String?> _createOptionalSignedUrl(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    try {
      return await _client.storage
          .from(AppConstants.storageBucket)
          .createSignedUrl(trimmed, AppConstants.previewSignedUrlSeconds);
    } catch (_) {
      return null;
    }
  }

  /// Pemetaan error validasi, Storage, PostgREST, dan jaringan ke Bahasa Indonesia.
  String mapErrorMessage(Object error) {
    if (error is MediaValidationException) {
      return error.message;
    }
    if (error is PublishValidationException) {
      return error.message;
    }
    if (error is StorageException) {
      final msg = error.message.toLowerCase();
      if (error.statusCode == '413' ||
          msg.contains('payload too large') ||
          msg.contains('exceeded') ||
          msg.contains('maximum allowed size')) {
        return 'Ukuran file melebihi batas server (pratinjau maks. 5 MB, file asli maks. 25 MB).';
      }
      if (error.statusCode == '409' ||
          msg.contains('already exists') ||
          msg.contains('duplicate')) {
        return 'Berkas sudah ada di penyimpanan dan tidak dapat ditimpa. Silakan coba lagi.';
      }
      if (error.statusCode == '403' ||
          msg.contains('row-level security') ||
          msg.contains('unauthorized')) {
        return 'Izin unggah atau ubah berkas ditolak. Pastikan sesi login aktif dan format berkas sesuai.';
      }
      if (error.statusCode == '404') {
        return 'Berkas tidak ditemukan di penyimpanan server.';
      }
      return 'Gagal mengunggah berkas ke penyimpanan server. Silakan coba lagi.';
    }
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Akses penyimpanan karya ditolak. Pastikan sesi login Anda masih aktif.';
      }
      if (error.code == '40P01') {
        return 'Terjadi antrean transaksi bersamaan. Silakan coba lagi.';
      }
      if (error.code == '22P02') {
        return 'Format data yang dikirim tidak valid.';
      }
      if (error.code == '23514') {
        final lower = error.message.toLowerCase();
        if (lower.contains('artworks_title_length')) {
          return 'Judul karya harus terdiri dari 3–100 karakter.';
        }
        if (lower.contains('artworks_description_length')) {
          return 'Deskripsi karya harus terdiri dari 10–5.000 karakter.';
        }
        if (lower.contains('artworks_price_max_limit')) {
          return 'Harga karya maksimal Rp 100.000.000.';
        }
        if (lower.contains('artwork_assets_size_valid')) {
          return 'Ukuran file asli harus antara 1 byte hingga 25 MB.';
        }
        return 'Data karya tidak memenuhi aturan (judul, kategori, atau harga lisensi tidak valid).';
      }
      if (error.code == '23505') {
        return 'Data karya atau berkas aset sudah terdaftar.';
      }
      final msg = error.message.trim();
      if (error.code == 'P0001' && msg.isNotEmpty) {
        return msg;
      }
      return 'Gagal menyimpan katalog karya ke server. Silakan coba lagi.';
    }

    if (error is TimeoutException || error is AuthRetryableFetchException) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception') ||
        raw.contains('timeoutexception') ||
        raw.contains('timed out') ||
        raw.contains('network is unreachable')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }

    return 'Terjadi kendala saat memproses karya. Silakan coba beberapa saat lagi.';
  }

  static String _mimeTypeForExtension(String ext) {
    return switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'pdf' => 'application/pdf',
      'zip' => 'application/zip',
      _ => 'application/octet-stream',
    };
  }

  static String _sanitizeStorageFileName(
    String fileName, {
    required String fallbackExt,
  }) {
    final trimmed = fileName.trim();
    final dotIndex = trimmed.lastIndexOf('.');
    final rawBase = dotIndex > 0 ? trimmed.substring(0, dotIndex) : trimmed;
    final cleanBase = rawBase
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final base = cleanBase.isEmpty ? 'file' : cleanBase;
    return '$base.${fallbackExt.toLowerCase()}';
  }

  static String _generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }
}
