import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/artwork_model.dart';

/// Repository katalog publik Explore (tabel `artworks` + join `profiles` + Signed URL pratinjau).
/// Seluruh akses Supabase untuk fitur Explore diisolasi di kelas ini.
class ExploreRepository {
  const ExploreRepository();

  /// Mengambil daftar karya berstatus `active` atau `sold_out`, join metadata kreator,
  /// diurutkan terbaru (`created_at DESC`), lengkap dengan Signed URL pratinjau.
  Future<List<ArtworkModel>> fetchArtworks() async {
    final client = SupabaseConfig.client;

    final response = await client
        .from('artworks')
        .select(
          'id, creator_id, title, description, category, license_type, price, '
          'preview_url, status, city, latitude, longitude, created_at, updated_at, '
          'profiles(full_name, username, avatar_url, city)',
        )
        .inFilter('status', [
          ArtworkStatus.active.value,
          ArtworkStatus.soldOut.value,
        ])
        .order('created_at', ascending: false);

    final artworks = (response as List<dynamic>)
        .map((row) => ArtworkModel.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();

    return _attachPreviewSignedUrls(client, artworks);
  }

  /// Membuat Signed URL sementara untuk path relatif `preview_url` di bucket privat `rupaka-media`.
  Future<List<ArtworkModel>> _attachPreviewSignedUrls(
    SupabaseClient client,
    List<ArtworkModel> artworks,
  ) async {
    if (artworks.isEmpty) return artworks;

    final pathsToSign = artworks
        .map((art) => art.previewUrl.trim())
        .where((path) => path.isNotEmpty && !_isHttpUrl(path))
        .toSet()
        .toList();

    final signedByPath = <String, String>{};
    if (pathsToSign.isNotEmpty) {
      try {
        final signedResults = await client.storage
            .from(AppConstants.storageBucket)
            .createSignedUrlsResult(
              pathsToSign,
              AppConstants.previewSignedUrlSeconds,
            );

        for (final item in signedResults.whereType<SignedUrlSuccess>()) {
          if (item.signedUrl.isNotEmpty) {
            signedByPath[item.path] = item.signedUrl;
          }
        }
      } catch (_) {
        // Fallback: biarkan item tetap tampil dengan placeholder gambar di UI jika signing gagal.
      }
    }

    return artworks.map((art) {
      final rawPath = art.previewUrl.trim();
      if (rawPath.isEmpty) return art;

      final resolvedUrl =
          _isHttpUrl(rawPath) ? rawPath : signedByPath[rawPath];
      if (resolvedUrl == null || resolvedUrl.isEmpty) return art;

      return art.copyWith(previewSignedUrl: resolvedUrl);
    }).toList();
  }

  bool _isHttpUrl(String value) {
    return value.startsWith('http://') || value.startsWith('https://');
  }

  /// Mendeteksi apakah error berasal dari gangguan koneksi / mode offline.
  bool isNetworkError(Object error) {
    if (error is TimeoutException) return true;

    final raw = error.toString().toLowerCase();
    return raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception') ||
        raw.contains('network') ||
        raw.contains('connection refused') ||
        raw.contains('connection reset') ||
        raw.contains('connection closed') ||
        raw.contains('no address associated') ||
        raw.contains('offline');
  }

  /// Mengubah error Supabase/jaringan menjadi pesan Bahasa Indonesia ramah pengguna.
  String mapErrorMessage(Object error) {
    if (error is StateError) {
      return error.message;
    }

    if (error is TimeoutException) {
      return 'Koneksi ke server terlalu lama. Periksa jaringan lalu coba lagi.';
    }

    if (error is PostgrestException) {
      if (error.message.toLowerCase().contains('jwt')) {
        return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
      }
      return 'Gagal memuat katalog karya dari server. Silakan coba lagi.';
    }

    if (error is StorageException) {
      return 'Gagal memuat pratinjau karya dari penyimpanan. Silakan coba lagi.';
    }

    if (isNetworkError(error)) {
      return 'Tidak dapat terhubung ke internet. Periksa koneksi Anda lalu coba lagi.';
    }

    return 'Terjadi kendala saat memuat katalog karya. Silakan coba beberapa saat lagi.';
  }
}

