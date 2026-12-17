/// Model ulasan pembeli terverifikasi sesuai tabel `public.reviews`.
class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.artworkId,
    required this.orderId,
    required this.buyerId,
    required this.rating,
    required this.comment,
    this.createdAt,
    this.buyerName,
    this.buyerUsername,
    this.buyerAvatarUrl,
  });

  final String id;
  final String artworkId;
  final String orderId;
  final String buyerId;
  final int rating;
  final String comment;
  final DateTime? createdAt;

  // Field join opsional dari `profiles` pembeli
  final String? buyerName;
  final String? buyerUsername;
  final String? buyerAvatarUrl;

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    final profileMap = json['profiles'] is Map<String, dynamic>
        ? json['profiles'] as Map<String, dynamic>
        : null;

    return ReviewModel(
      id: (json['id'] ?? '').toString(),
      artworkId: (json['artwork_id'] ?? '').toString(),
      orderId: (json['order_id'] ?? '').toString(),
      buyerId: (json['buyer_id'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toInt() ?? 5,
      comment: (json['comment'] ?? '').toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      buyerName: (json['buyer_name'] ?? profileMap?['full_name']) as String?,
      buyerUsername:
          (json['buyer_username'] ?? profileMap?['username']) as String?,
      buyerAvatarUrl:
          (json['buyer_avatar_url'] ?? profileMap?['avatar_url']) as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'artwork_id': artworkId,
      'order_id': orderId,
      'buyer_id': buyerId,
      'rating': rating,
      'comment': comment,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      if (buyerName != null) 'buyer_name': buyerName,
      if (buyerUsername != null) 'buyer_username': buyerUsername,
      if (buyerAvatarUrl != null) 'buyer_avatar_url': buyerAvatarUrl,
    };
  }

  ReviewModel copyWith({
    String? id,
    String? artworkId,
    String? orderId,
    String? buyerId,
    int? rating,
    String? comment,
    DateTime? createdAt,
    String? buyerName,
    String? buyerUsername,
    String? buyerAvatarUrl,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      artworkId: artworkId ?? this.artworkId,
      orderId: orderId ?? this.orderId,
      buyerId: buyerId ?? this.buyerId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      createdAt: createdAt ?? this.createdAt,
      buyerName: buyerName ?? this.buyerName,
      buyerUsername: buyerUsername ?? this.buyerUsername,
      buyerAvatarUrl: buyerAvatarUrl ?? this.buyerAvatarUrl,
    );
  }
}
