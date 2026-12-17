import '../core/constants/app_constants.dart';

/// Model katalog karya digital sesuai tabel `public.artworks` (+ metadata join kreator opsional).
class ArtworkModel {
  const ArtworkModel({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.description,
    required this.category,
    required this.licenseType,
    required this.price,
    required this.previewUrl,
    this.status = 'active',
    this.city,
    this.latitude,
    this.longitude,
    this.createdAt,
    this.updatedAt,
    this.creatorName,
    this.creatorUsername,
    this.creatorAvatarUrl,
    this.creatorCity,
    this.creatorQrisImageUrl,
    this.previewSignedUrl,
    this.distanceKm,
  });

  final String id;
  final String creatorId;
  final String title;
  final String description;
  final String category;
  final String licenseType;
  final int price;
  final String previewUrl;
  final String status;
  final String? city;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Metadata join dari `profiles` & data runtime klien (Signed URL / GPS Haversine)
  final String? creatorName;
  final String? creatorUsername;
  final String? creatorAvatarUrl;
  final String? creatorCity;
  final String? creatorQrisImageUrl;
  final String? previewSignedUrl;
  final double? distanceKm;

  ArtworkCategory get categoryEnum => ArtworkCategory.fromValue(category);
  LicenseType get licenseEnum => LicenseType.fromValue(licenseType);
  ArtworkStatus get statusEnum => ArtworkStatus.fromValue(status);

  bool get isFree => licenseType == LicenseType.personal.value && price == 0;
  bool get isSoldOut => status == ArtworkStatus.soldOut.value;
  bool get isArchived => status == ArtworkStatus.archived.value;
  bool get isActive => status == ArtworkStatus.active.value;
  bool get hasCoordinates => latitude != null && longitude != null;

  factory ArtworkModel.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profiles'] is Map<String, dynamic>
        ? json['profiles'] as Map<String, dynamic>
        : null;

    return ArtworkModel(
      id: (json['id'] ?? '').toString(),
      creatorId: (json['creator_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      category: (json['category'] ?? ArtworkCategory.ilustrasi.value).toString(),
      licenseType:
          (json['license_type'] ?? LicenseType.personal.value).toString(),
      price: (json['price'] as num?)?.toInt() ?? 0,
      previewUrl: (json['preview_url'] ?? '').toString(),
      status: (json['status'] ?? ArtworkStatus.active.value).toString(),
      city: json['city'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      creatorName:
          (json['creator_name'] ?? profileMap?['full_name']) as String?,
      creatorUsername:
          (json['creator_username'] ?? profileMap?['username']) as String?,
      creatorAvatarUrl:
          (json['creator_avatar_url'] ?? profileMap?['avatar_url']) as String?,
      creatorCity: (json['creator_city'] ?? profileMap?['city']) as String?,
      creatorQrisImageUrl: (json['creator_qris_image_url'] ??
          profileMap?['qris_image_url']) as String?,
      previewSignedUrl: json['preview_signed_url'] as String?,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'creator_id': creatorId,
      'title': title,
      'description': description,
      'category': category,
      'license_type': licenseType,
      'price': price,
      'preview_url': previewUrl,
      'status': status,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
      if (creatorName != null) 'creator_name': creatorName,
      if (creatorUsername != null) 'creator_username': creatorUsername,
      if (creatorAvatarUrl != null) 'creator_avatar_url': creatorAvatarUrl,
      if (creatorCity != null) 'creator_city': creatorCity,
      if (creatorQrisImageUrl != null)
        'creator_qris_image_url': creatorQrisImageUrl,
      if (previewSignedUrl != null) 'preview_signed_url': previewSignedUrl,
      if (distanceKm != null) 'distance_km': distanceKm,
    };
  }

  /// Payload bersih khusus insert/update kolom tabel `public.artworks`.
  Map<String, dynamic> toDbJson() {
    return {
      'creator_id': creatorId,
      'title': title,
      'description': description,
      'category': category,
      'license_type': licenseType,
      'price': price,
      'preview_url': previewUrl,
      'status': status,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  ArtworkModel copyWith({
    String? id,
    String? creatorId,
    String? title,
    String? description,
    String? category,
    String? licenseType,
    int? price,
    String? previewUrl,
    String? status,
    String? city,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? creatorName,
    String? creatorUsername,
    String? creatorAvatarUrl,
    String? creatorCity,
    String? creatorQrisImageUrl,
    String? previewSignedUrl,
    double? distanceKm,
  }) {
    return ArtworkModel(
      id: id ?? this.id,
      creatorId: creatorId ?? this.creatorId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      licenseType: licenseType ?? this.licenseType,
      price: price ?? this.price,
      previewUrl: previewUrl ?? this.previewUrl,
      status: status ?? this.status,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      creatorName: creatorName ?? this.creatorName,
      creatorUsername: creatorUsername ?? this.creatorUsername,
      creatorAvatarUrl: creatorAvatarUrl ?? this.creatorAvatarUrl,
      creatorCity: creatorCity ?? this.creatorCity,
      creatorQrisImageUrl: creatorQrisImageUrl ?? this.creatorQrisImageUrl,
      previewSignedUrl: previewSignedUrl ?? this.previewSignedUrl,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
