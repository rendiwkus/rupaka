import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';

/// Snapshot draf form publikasi yang disimpan di `shared_preferences`
/// dengan key `rupaka_publish_draft_v1` sesuai `docs/SDD.md` Bagian 7.
class PublishDraft {
  const PublishDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.licenseType,
    required this.price,
    required this.savedAt,
    this.city,
    this.latitude,
    this.longitude,
  });

  final String title;
  final String description;
  final String category;
  final String licenseType;
  final int price;
  final String? city;
  final double? latitude;
  final double? longitude;
  final DateTime savedAt;

  ArtworkCategory get categoryEnum => ArtworkCategory.fromValue(category);
  LicenseType get licenseEnum => LicenseType.fromValue(licenseType);
  bool get hasCoordinates => latitude != null && longitude != null;

  bool get hasContent {
    return title.trim().isNotEmpty ||
        description.trim().isNotEmpty ||
        (city?.trim().isNotEmpty ?? false) ||
        hasCoordinates ||
        category != ArtworkCategory.ilustrasi.value ||
        licenseType != LicenseType.personal.value ||
        price != 0;
  }

  factory PublishDraft.fromJson(Map<String, dynamic> json) {
    final rawSavedAt = json['savedAt']?.toString();
    final rawCity = json['city'] as String?;
    final trimmedCity = rawCity?.trim();

    return PublishDraft(
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category:
          (json['category'] ?? ArtworkCategory.ilustrasi.value).toString(),
      licenseType:
          (json['licenseType'] ?? LicenseType.personal.value).toString(),
      price: (json['price'] as num?)?.toInt() ?? 0,
      city: (trimmedCity == null || trimmedCity.isEmpty) ? null : trimmedCity,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      savedAt: rawSavedAt != null
          ? (DateTime.tryParse(rawSavedAt) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    final trimmedCity = city?.trim();
    return {
      'title': title,
      'description': description,
      'category': category,
      'licenseType': licenseType,
      'price': price,
      'city': (trimmedCity == null || trimmedCity.isEmpty) ? null : trimmedCity,
      'latitude': latitude,
      'longitude': longitude,
      'savedAt': savedAt.toIso8601String(),
    };
  }
}

/// Layanan penyimpanan draf lokal form Publish memakai `shared_preferences`.
class DraftStorageService {
  const DraftStorageService();

  static const String storageKey = AppConstants.prefPublishDraftKey;

  Future<void> saveDraft(PublishDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(draft.toJson()));
  }

  Future<PublishDraft?> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final draft = PublishDraft.fromJson(Map<String, dynamic>.from(decoded));
      return draft.hasContent ? draft : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
