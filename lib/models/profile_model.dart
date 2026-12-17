/// Model pengguna Rupaka (peran ganda Kreator & Pembeli) sesuai tabel `public.profiles`.
class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.username,
    this.bio = '',
    this.avatarUrl,
    this.qrisImageUrl,
    this.city,
    this.latitude,
    this.longitude,
    this.createdAt,
    this.updatedAt,
    this.avatarSignedUrl,
    this.qrisSignedUrl,
  });

  final String id;
  final String fullName;
  final String username;
  final String bio;
  final String? avatarUrl;
  final String? qrisImageUrl;
  final String? city;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Signed URL sementara di sisi klien (tidak disimpan ke kolom DB)
  final String? avatarSignedUrl;
  final String? qrisSignedUrl;

  bool get hasQris => qrisImageUrl != null && qrisImageUrl!.trim().isNotEmpty;

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      bio: (json['bio'] ?? '').toString(),
      avatarUrl: json['avatar_url'] as String?,
      qrisImageUrl: json['qris_image_url'] as String?,
      city: json['city'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      avatarSignedUrl: json['avatar_signed_url'] as String?,
      qrisSignedUrl: json['qris_signed_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'bio': bio,
      'avatar_url': avatarUrl,
      'qris_image_url': qrisImageUrl,
      'city': city,
      'latitude': latitude,
      'longitude': longitude,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  ProfileModel copyWith({
    String? id,
    String? fullName,
    String? username,
    String? bio,
    String? avatarUrl,
    String? qrisImageUrl,
    String? city,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? avatarSignedUrl,
    String? qrisSignedUrl,
  }) {
    return ProfileModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      qrisImageUrl: qrisImageUrl ?? this.qrisImageUrl,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      avatarSignedUrl: avatarSignedUrl ?? this.avatarSignedUrl,
      qrisSignedUrl: qrisSignedUrl ?? this.qrisSignedUrl,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
