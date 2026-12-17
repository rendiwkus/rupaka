import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../models/artwork_model.dart';

/// Layanan cache lokal galeri Explore berbasis `shared_preferences`.
/// Menyimpan maksimal 50 item [ArtworkModel] terakhir pada key tetap
/// `'rupaka_explore_cache_v1'` dengan format `{ "updatedAt": ISO8601, "items": [...] }`.
class ExploreCacheService {
  const ExploreCacheService();

  static const String cacheKey = AppConstants.prefExploreCacheKey;
  static const int maxItems = AppConstants.maxExploreCacheItems;

  /// Menyimpan maksimal [maxItems] (50) karya terakhir ke penyimpanan lokal.
  Future<bool> saveArtworks(
    List<ArtworkModel> artworks, {
    DateTime? updatedAt,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, dynamic>{
        'updatedAt': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
        'items': artworks
            .take(maxItems)
            .map((artwork) => artwork.toJson())
            .toList(growable: false),
      };
      return await prefs.setString(cacheKey, jsonEncode(payload));
    } catch (_) {
      return false;
    }
  }

  /// Membaca daftar karya terakhir dari cache lokal saat perangkat offline.
  /// Mengembalikan list kosong jika cache belum tersedia atau data rusak.
  Future<List<ArtworkModel>> loadCachedArtworks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cacheKey);
      if (raw == null || raw.trim().isEmpty) {
        return const [];
      }

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return const [];
      }

      final items = decoded['items'];
      if (items is! List) {
        return const [];
      }

      return items
          .whereType<Map>()
          .take(maxItems)
          .map((item) => ArtworkModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  /// Membaca timestamp pembaruan terakhir cache (opsional untuk diagnostik/test).
  Future<DateTime?> loadUpdatedAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(cacheKey);
      if (raw == null || raw.trim().isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final updatedAtRaw = decoded['updatedAt'];
      if (updatedAtRaw is! String) return null;
      return DateTime.tryParse(updatedAtRaw);
    } catch (_) {
      return null;
    }
  }

  /// Menghapus cache lokal galeri Explore.
  Future<bool> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(cacheKey);
    } catch (_) {
      return false;
    }
  }
}

