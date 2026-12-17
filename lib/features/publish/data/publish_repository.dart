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

  static final Random _secureRandom = Random.secure();

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client => _clientOverride ?? SupabaseConfig.client;

  /// Memvalidasi input, mengunggah pratinjau & file asli ke `rupaka-media`,
  /// lalu menyimpan ke `artworks` dan `artwork_assets`.
  /// Jika insert `artwork_assets` gagal, baris `artworks` otomatis di-rollback.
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

    // Tahap 1: Upload pratinjau ke bucket 'rupaka-media'
    onProgress?.call(0.33, stepUploadingPreview);
    await _client.storage.from(AppConstants.storageBucket).uploadBinary(
          previewPath,
          preview.bytes,
          fileOptions: FileOptions(
            upsert: false,
            contentType: _mimeTypeForExtension(previewExt),
          ),
        );

    // Tahap 2: Upload file asli ke bucket 'rupaka-media'
    onProgress?.call(0.66, stepUploadingAsset);
    await _client.storage.from(AppConstants.storageBucket).uploadBinary(
          assetPath,
          asset.bytes,
          fileOptions: FileOptions(
            upsert: false,
            contentType: _mimeTypeForExtension(assetExt),
          ),
        );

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

    try {
      await _client.from('artwork_assets').insert({
        'artwork_id': artworkId,
        'file_url': assetPath,
        'file_name': asset.fileName.trim(),
        'file_size_bytes': asset.sizeBytes,
      });
    } catch (_) {
      // Rollback baris `artworks` agar tidak ada karya tanpa file asli di katalog.
      try {
        await _client
            .from('artworks')
            .delete()
            .eq('id', artworkId)
            .eq('creator_id', trimmedCreatorId);
      } catch (_) {
        // Biarkan error utama yang dikembalikan ke caller.
      }
      rethrow;
    }

    onProgress?.call(1.0, stepSavingCatalog);
    return ArtworkModel.fromJson(insertedArtwork);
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
      if (error.statusCode == '403' ||
          msg.contains('row-level security') ||
          msg.contains('unauthorized')) {
        return 'Izin unggah file ditolak. Pastikan Anda sudah login dengan akun yang aktif.';
      }
      return 'Gagal mengunggah berkas ke penyimpanan server. Silakan coba lagi.';
    }
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Akses penyimpanan karya ditolak. Pastikan sesi login Anda masih aktif.';
      }
      if (error.code == '23514') {
        return 'Data karya tidak memenuhi aturan (judul, kategori, atau harga lisensi tidak valid).';
      }
      if (error.code == '23505') {
        return 'Data karya atau berkas aset sudah terdaftar.';
      }
      return 'Gagal menyimpan katalog karya ke server. Silakan coba lagi.';
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception') ||
        raw.contains('timeoutexception') ||
        raw.contains('timed out')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
    }

    return 'Terjadi kendala saat mempublikasikan karya. Silakan coba beberapa saat lagi.';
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
