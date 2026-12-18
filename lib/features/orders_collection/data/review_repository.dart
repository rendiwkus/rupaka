import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/review_model.dart';
import 'orders_collection_helpers.dart';

/// Repository Verified Review (T25) — hanya pembeli `approved` yang dapat mengulas
/// 1 kali per `order_id` (ditegakkan di UI dan RLS/UNIQUE PostgreSQL).
class ReviewRepository {
  const ReviewRepository();

  Future<bool> hasReviewedOrder(String orderId) async {
    final row = await SupabaseConfig.client
        .from('reviews')
        .select('id')
        .eq('order_id', orderId)
        .maybeSingle();
    return row != null;
  }

  /// Mengambil seluruh `order_id` yang sudah diulas pembeli dalam 1 query (memakai `idx_reviews_buyer`).
  Future<Set<String>> fetchReviewedOrderIds(String buyerId) async {
    final rows = await SupabaseConfig.client
        .from('reviews')
        .select('order_id')
        .eq('buyer_id', buyerId);
    return rows
        .map((row) => (row['order_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<ReviewModel> submitReview({
    required String artworkId,
    required String orderId,
    required String buyerId,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating wajib dipilih antara 1 sampai 5 bintang.');
    }
    final trimmed = comment.trim();
    if (trimmed.length < AppConstants.minReviewCommentLength) {
      throw ArgumentError(
        'Komentar ulasan wajib diisi minimal '
        '${AppConstants.minReviewCommentLength} karakter.',
      );
    }
    if (trimmed.length > maxReviewCommentLength) {
      throw ArgumentError(
        'Komentar ulasan maksimal $maxReviewCommentLength karakter.',
      );
    }

    final row = await SupabaseConfig.client
        .from('reviews')
        .insert({
          'artwork_id': artworkId,
          'order_id': orderId,
          'buyer_id': buyerId,
          'rating': rating,
          'comment': trimmed,
        })
        .select()
        .single();

    return ReviewModel.fromJson(Map<String, dynamic>.from(row));
  }

  bool isDuplicateReviewError(Object error) {
    return error is PostgrestException && error.code == '23505';
  }

  String mapErrorMessage(Object error) {
    return mapSupabaseFeatureError(
      error,
      fallback: 'Gagal mengirim ulasan. Silakan coba lagi.',
      uniqueMessage: 'Pesanan ini sudah pernah Anda ulas.',
      permissionMessage:
          'Hanya pembeli dengan pesanan yang disetujui yang dapat mengirim ulasan.',
    );
  }
}
