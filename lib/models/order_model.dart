import '../core/constants/app_constants.dart';

/// Model pesanan & klaim karya sesuai tabel `public.orders` (+ relasi opsional).
class OrderModel {
  const OrderModel({
    required this.id,
    required this.artworkId,
    required this.buyerId,
    required this.creatorId,
    required this.amount,
    this.paymentProofUrl,
    this.status = 'pending',
    this.rejectionReason,
    this.licenseCode,
    this.createdAt,
    this.verifiedAt,
    this.artworkTitle,
    this.artworkLicenseType,
    this.artworkStatus,
    this.artworkPreviewUrl,
    this.buyerName,
    this.buyerUsername,
    this.creatorName,
    this.paymentProofSignedUrl,
    this.previewSignedUrl,
  });

  final String id;
  final String artworkId;
  final String buyerId;
  final String creatorId;
  final int amount;
  final String? paymentProofUrl;
  final String status;
  final String? rejectionReason;
  final String? licenseCode;
  final DateTime? createdAt;
  final DateTime? verifiedAt;

  // Field join opsional untuk layar Pesanan Masuk & Koleksi Saya
  final String? artworkTitle;
  final String? artworkLicenseType;
  final String? artworkStatus;
  final String? artworkPreviewUrl;
  final String? buyerName;
  final String? buyerUsername;
  final String? creatorName;
  final String? paymentProofSignedUrl;
  final String? previewSignedUrl;

  OrderStatus get statusEnum => OrderStatus.fromValue(status);
  bool get isPending => status == OrderStatus.pending.value;
  bool get isApproved => status == OrderStatus.approved.value;
  bool get isRejected => status == OrderStatus.rejected.value;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final artworkMap = json['artworks'] is Map<String, dynamic>
        ? json['artworks'] as Map<String, dynamic>
        : null;
    final buyerMap = json['buyer'] is Map<String, dynamic>
        ? json['buyer'] as Map<String, dynamic>
        : (json['profiles'] is Map<String, dynamic>
            ? json['profiles'] as Map<String, dynamic>
            : null);
    final creatorMap = json['creator'] is Map<String, dynamic>
        ? json['creator'] as Map<String, dynamic>
        : (artworkMap?['profiles'] is Map<String, dynamic>
            ? artworkMap!['profiles'] as Map<String, dynamic>
            : null);

    return OrderModel(
      id: (json['id'] ?? '').toString(),
      artworkId: (json['artwork_id'] ?? '').toString(),
      buyerId: (json['buyer_id'] ?? '').toString(),
      creatorId: (json['creator_id'] ?? '').toString(),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      paymentProofUrl: json['payment_proof_url'] as String?,
      status: (json['status'] ?? OrderStatus.pending.value).toString(),
      rejectionReason: json['rejection_reason'] as String?,
      licenseCode: json['license_code'] as String?,
      createdAt: _parseDate(json['created_at']),
      verifiedAt: _parseDate(json['verified_at']),
      artworkTitle: (json['artwork_title'] ?? artworkMap?['title']) as String?,
      artworkLicenseType: (json['artwork_license_type'] ??
          artworkMap?['license_type']) as String?,
      artworkStatus:
          (json['artwork_status'] ?? artworkMap?['status']) as String?,
      artworkPreviewUrl: (json['artwork_preview_url'] ??
          artworkMap?['preview_url']) as String?,
      buyerName: (json['buyer_name'] ?? buyerMap?['full_name']) as String?,
      buyerUsername:
          (json['buyer_username'] ?? buyerMap?['username']) as String?,
      creatorName:
          (json['creator_name'] ?? creatorMap?['full_name']) as String?,
      paymentProofSignedUrl: json['payment_proof_signed_url'] as String?,
      previewSignedUrl: json['preview_signed_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'artwork_id': artworkId,
      'buyer_id': buyerId,
      'creator_id': creatorId,
      'amount': amount,
      'payment_proof_url': paymentProofUrl,
      'status': status,
      'rejection_reason': rejectionReason,
      'license_code': licenseCode,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (verifiedAt != null) 'verified_at': verifiedAt!.toIso8601String(),
      if (artworkTitle != null) 'artwork_title': artworkTitle,
      if (artworkLicenseType != null)
        'artwork_license_type': artworkLicenseType,
      if (artworkStatus != null) 'artwork_status': artworkStatus,
      if (artworkPreviewUrl != null) 'artwork_preview_url': artworkPreviewUrl,
      if (buyerName != null) 'buyer_name': buyerName,
      if (buyerUsername != null) 'buyer_username': buyerUsername,
      if (creatorName != null) 'creator_name': creatorName,
      if (paymentProofSignedUrl != null)
        'payment_proof_signed_url': paymentProofSignedUrl,
      if (previewSignedUrl != null) 'preview_signed_url': previewSignedUrl,
    };
  }

  OrderModel copyWith({
    String? id,
    String? artworkId,
    String? buyerId,
    String? creatorId,
    int? amount,
    String? paymentProofUrl,
    String? status,
    String? rejectionReason,
    String? licenseCode,
    DateTime? createdAt,
    DateTime? verifiedAt,
    String? artworkTitle,
    String? artworkLicenseType,
    String? artworkStatus,
    String? artworkPreviewUrl,
    String? buyerName,
    String? buyerUsername,
    String? creatorName,
    String? paymentProofSignedUrl,
    String? previewSignedUrl,
  }) {
    return OrderModel(
      id: id ?? this.id,
      artworkId: artworkId ?? this.artworkId,
      buyerId: buyerId ?? this.buyerId,
      creatorId: creatorId ?? this.creatorId,
      amount: amount ?? this.amount,
      paymentProofUrl: paymentProofUrl ?? this.paymentProofUrl,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      licenseCode: licenseCode ?? this.licenseCode,
      createdAt: createdAt ?? this.createdAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      artworkTitle: artworkTitle ?? this.artworkTitle,
      artworkLicenseType: artworkLicenseType ?? this.artworkLicenseType,
      artworkStatus: artworkStatus ?? this.artworkStatus,
      artworkPreviewUrl: artworkPreviewUrl ?? this.artworkPreviewUrl,
      buyerName: buyerName ?? this.buyerName,
      buyerUsername: buyerUsername ?? this.buyerUsername,
      creatorName: creatorName ?? this.creatorName,
      paymentProofSignedUrl:
          paymentProofSignedUrl ?? this.paymentProofSignedUrl,
      previewSignedUrl: previewSignedUrl ?? this.previewSignedUrl,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
