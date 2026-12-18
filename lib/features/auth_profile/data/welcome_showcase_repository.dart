import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';

/// Pola ilustrasi vektor fallback jika foto jaringan & aset lokal gagal dimuat.
enum ShowcaseFallbackPattern { arch, grid, horizon, stripes, pages, circle }

/// Model ringan satu kartu karya pada Living Gallery Marquee di `WelcomeScreen`.
class WelcomeShowcaseItem {
  const WelcomeShowcaseItem({
    required this.id,
    required this.title,
    required this.category,
    required this.license,
    required this.price,
    required this.creatorName,
    required this.fallbackPattern,
    this.previewUrl,
    this.previewSignedUrl,
    this.assetFallbackPath,
    this.updatedAt,
    this.isRemote = false,
  });

  final String id;
  final String title;
  final String category;
  final LicenseType license;
  final int price;
  final String creatorName;
  final ShowcaseFallbackPattern fallbackPattern;
  final String? previewUrl;
  final String? previewSignedUrl;
  final String? assetFallbackPath;
  final DateTime? updatedAt;
  final bool isRemote;

  String get categoryLabel {
    final trimmed = category.trim();
    for (final item in ArtworkCategory.values) {
      if (item.value == trimmed.toLowerCase() || item.label == trimmed) {
        return item.label;
      }
    }
    return trimmed.isEmpty ? ArtworkCategory.ilustrasi.label : trimmed;
  }

  String? get resolvedNetworkUrl {
    final signed = previewSignedUrl?.trim();
    if (signed != null && _isHttpUrl(signed)) return signed;
    final raw = previewUrl?.trim();
    if (raw != null && _isHttpUrl(raw)) return raw;
    return null;
  }

  WelcomeShowcaseItem copyWith({
    String? previewSignedUrl,
    String? assetFallbackPath,
  }) {
    return WelcomeShowcaseItem(
      id: id,
      title: title,
      category: category,
      license: license,
      price: price,
      creatorName: creatorName,
      fallbackPattern: fallbackPattern,
      previewUrl: previewUrl,
      previewSignedUrl: previewSignedUrl ?? this.previewSignedUrl,
      assetFallbackPath: assetFallbackPath ?? this.assetFallbackPath,
      updatedAt: updatedAt,
      isRemote: isRemote,
    );
  }

  factory WelcomeShowcaseItem.fromRpcJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] ?? 'ilustrasi').toString();
    final catEnum = ArtworkCategory.fromValue(rawCategory);
    final rawPrice = json['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toInt()
        : int.tryParse(rawPrice?.toString() ?? '') ?? 0;

    return WelcomeShowcaseItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Karya Digital').toString().trim(),
      category: catEnum.value,
      license: LicenseType.fromValue(json['license_type']?.toString()),
      price: parsedPrice < 0 ? 0 : parsedPrice,
      creatorName: (json['creator_name'] ?? 'Kreator Rupaka').toString().trim(),
      previewUrl: json['preview_url']?.toString().trim(),
      assetFallbackPath: _fallbackAssetForCategory(catEnum),
      fallbackPattern: _patternForCategory(catEnum),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
      isRemote: true,
    );
  }

  factory WelcomeShowcaseItem.fromCacheJson(Map<String, dynamic> json) {
    final rawCategory = (json['category'] ?? 'ilustrasi').toString();
    final catEnum = ArtworkCategory.fromValue(rawCategory);
    final rawPrice = json['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toInt()
        : int.tryParse(rawPrice?.toString() ?? '') ?? 0;

    return WelcomeShowcaseItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Karya Digital').toString().trim(),
      category: catEnum.value,
      license: LicenseType.fromValue(json['license']?.toString()),
      price: parsedPrice < 0 ? 0 : parsedPrice,
      creatorName: (json['creatorName'] ?? 'Kreator Rupaka').toString().trim(),
      previewUrl: json['previewUrl']?.toString().trim(),
      previewSignedUrl: json['previewSignedUrl']?.toString().trim(),
      assetFallbackPath:
          json['assetFallbackPath']?.toString() ??
          _fallbackAssetForCategory(catEnum),
      fallbackPattern: _patternForCategory(catEnum),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      isRemote: true,
    );
  }

  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'license': license.value,
      'price': price,
      'creatorName': creatorName,
      'previewUrl': previewUrl,
      'previewSignedUrl': previewSignedUrl,
      'assetFallbackPath': assetFallbackPath,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  static bool _isHttpUrl(String value) {
    return value.startsWith('http://') || value.startsWith('https://');
  }

  static String _fallbackAssetForCategory(ArtworkCategory category) {
    return switch (category) {
      ArtworkCategory.ilustrasi =>
        'assets/images/showcase/showcase_ilustrasi.jpg',
      ArtworkCategory.template =>
        'assets/images/showcase/showcase_template.jpg',
      ArtworkCategory.fotografi || ArtworkCategory.preset =>
        'assets/images/showcase/showcase_fotografi.jpg',
      ArtworkCategory.ebook => 'assets/images/showcase/showcase_ebook.jpg',
    };
  }

  static ShowcaseFallbackPattern _patternForCategory(ArtworkCategory category) {
    return switch (category) {
      ArtworkCategory.ilustrasi => ShowcaseFallbackPattern.arch,
      ArtworkCategory.template => ShowcaseFallbackPattern.grid,
      ArtworkCategory.fotografi => ShowcaseFallbackPattern.horizon,
      ArtworkCategory.preset => ShowcaseFallbackPattern.stripes,
      ArtworkCategory.ebook => ShowcaseFallbackPattern.pages,
    };
  }
}

/// Repository Landing Space dinamis (`WelcomeScreen` — Task U02).
/// Mengambil karya `active` terbaru lewat RPC publik `get_welcome_showcase`,
/// menghasilkan Signed URL pratinjau (aman bagi `anon`), dan menyimpan cache lokal.
class WelcomeShowcaseRepository {
  const WelcomeShowcaseRepository();

  static const int maxShowcaseItems = 8;

  static const List<WelcomeShowcaseItem> curatedFallbacks = [
    WelcomeShowcaseItem(
      id: 'curated-1',
      title: 'Arsip Botani Nusantara',
      category: 'ilustrasi',
      license: LicenseType.commercial,
      price: 75000,
      creatorName: 'Studio Rupa',
      assetFallbackPath: 'assets/images/showcase/showcase_ilustrasi.jpg',
      fallbackPattern: ShowcaseFallbackPattern.arch,
    ),
    WelcomeShowcaseItem(
      id: 'curated-2',
      title: 'Kit Editorial Majalah',
      category: 'template',
      license: LicenseType.personal,
      price: 0,
      creatorName: 'Sora Layout',
      assetFallbackPath: 'assets/images/showcase/showcase_template.jpg',
      fallbackPattern: ShowcaseFallbackPattern.grid,
    ),
    WelcomeShowcaseItem(
      id: 'curated-3',
      title: 'Senja Pelabuhan Buleleng',
      category: 'fotografi',
      license: LicenseType.exclusive,
      price: 250000,
      creatorName: 'Lensa Bali Utara',
      assetFallbackPath: 'assets/images/showcase/showcase_fotografi.jpg',
      fallbackPattern: ShowcaseFallbackPattern.horizon,
    ),
    WelcomeShowcaseItem(
      id: 'curated-4',
      title: 'Panduan Tipografi Grid',
      category: 'ebook',
      license: LicenseType.personal,
      price: 0,
      creatorName: 'Aksara Press',
      assetFallbackPath: 'assets/images/showcase/showcase_ebook.jpg',
      fallbackPattern: ShowcaseFallbackPattern.pages,
    ),
    WelcomeShowcaseItem(
      id: 'curated-5',
      title: 'Film Hangat Pesisir',
      category: 'preset',
      license: LicenseType.commercial,
      price: 45000,
      creatorName: 'Warna Pagi',
      assetFallbackPath: 'assets/images/showcase/showcase_fotografi.jpg',
      fallbackPattern: ShowcaseFallbackPattern.stripes,
    ),
    WelcomeShowcaseItem(
      id: 'curated-6',
      title: 'Poster Botani Tropis',
      category: 'ilustrasi',
      license: LicenseType.exclusive,
      price: 180000,
      creatorName: 'Karya Pohon',
      assetFallbackPath: 'assets/images/showcase/showcase_ilustrasi.jpg',
      fallbackPattern: ShowcaseFallbackPattern.circle,
    ),
    WelcomeShowcaseItem(
      id: 'curated-7',
      title: 'Dek Presentasi Studio',
      category: 'template',
      license: LicenseType.commercial,
      price: 60000,
      creatorName: 'Ruang Grid',
      assetFallbackPath: 'assets/images/showcase/showcase_template.jpg',
      fallbackPattern: ShowcaseFallbackPattern.grid,
    ),
    WelcomeShowcaseItem(
      id: 'curated-8',
      title: 'Monograf Desain Cetak',
      category: 'ebook',
      license: LicenseType.commercial,
      price: 55000,
      creatorName: 'Lini Editorial',
      assetFallbackPath: 'assets/images/showcase/showcase_ebook.jpg',
      fallbackPattern: ShowcaseFallbackPattern.pages,
    ),
  ];

  /// Memuat snapshot showcase terakhir dari `shared_preferences` agar tampil instan.
  Future<List<WelcomeShowcaseItem>> loadCachedShowcase() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.prefWelcomeShowcaseCacheKey);
      if (raw == null || raw.trim().isEmpty) return const [];

      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const [];
      final rawItems = decoded['items'];
      if (rawItems is! List) return const [];

      return rawItems
          .whereType<Map>()
          .map(
            (entry) => WelcomeShowcaseItem.fromCacheJson(
              Map<String, dynamic>.from(entry),
            ),
          )
          .where((item) => item.title.isNotEmpty)
          .take(maxShowcaseItems)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  /// Menyimpan maksimal 8 karya showcase terbaru ke `shared_preferences`.
  Future<void> saveCachedShowcase(List<WelcomeShowcaseItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
        'items': items
            .take(maxShowcaseItems)
            .map((item) => item.toCacheJson())
            .toList(growable: false),
      });
      await prefs.setString(AppConstants.prefWelcomeShowcaseCacheKey, payload);
    } catch (_) {
      // Gagal menulis cache non-kritis tidak boleh mengganggu WelcomeScreen.
    }
  }

  /// Memanggil RPC publik `get_welcome_showcase` lalu menandatangani URL pratinjau
  /// di `rupaka-media/previews/` (aman bagi pengguna `anon` maupun `authenticated`).
  Future<List<WelcomeShowcaseItem>> fetchLatestShowcase({
    int limit = maxShowcaseItems,
  }) async {
    if (!SupabaseConfig.isInitialized) return const [];

    final client = SupabaseConfig.client;
    final dynamic result = await client.rpc<dynamic>(
      'get_welcome_showcase',
      params: {'p_limit': limit},
    );

    if (result is! List) return const [];

    final parsed = result
        .whereType<Map>()
        .map(
          (row) => WelcomeShowcaseItem.fromRpcJson(
            Map<String, dynamic>.from(row),
          ),
        )
        .where((item) => item.id.isNotEmpty && item.title.isNotEmpty)
        .take(limit)
        .toList(growable: false);

    if (parsed.isEmpty) return const [];

    return _attachPreviewSignedUrls(client, parsed);
  }

  Future<List<WelcomeShowcaseItem>> _attachPreviewSignedUrls(
    SupabaseClient client,
    List<WelcomeShowcaseItem> items,
  ) async {
    final pathsToSign = items
        .map((item) => item.previewUrl?.trim() ?? '')
        .where(
          (path) =>
              path.isNotEmpty &&
              !path.startsWith('http://') &&
              !path.startsWith('https://'),
        )
        .toSet()
        .toList(growable: false);

    final signedByPath = <String, String>{};
    if (pathsToSign.isNotEmpty) {
      try {
        final signedResults = await client.storage
            .from(AppConstants.storageBucket)
            .createSignedUrlsResult(
              pathsToSign,
              AppConstants.previewSignedUrlSeconds,
            );
        for (final entry in signedResults.whereType<SignedUrlSuccess>()) {
          if (entry.signedUrl.isNotEmpty) {
            signedByPath[entry.path] = entry.signedUrl;
          }
        }
      } catch (_) {
        // Fallback ke aset lokal kurasi bila signing pratinjau gagal.
      }
    }

    return items
        .map((item) {
          final rawPath = item.previewUrl?.trim() ?? '';
          if (rawPath.isEmpty) return item;
          if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
            return item.copyWith(previewSignedUrl: rawPath);
          }
          final signed = signedByPath[rawPath];
          if (signed == null || signed.isEmpty) return item;
          return item.copyWith(previewSignedUrl: signed);
        })
        .toList(growable: false);
  }
}
