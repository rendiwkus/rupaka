import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/review_model.dart';
import '../../data/orders_collection_helpers.dart';
import '../../data/review_repository.dart';

/// State management Verified Review untuk pembeli dengan pesanan `approved` (T25).
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({ReviewRepository? repository})
      : _repository = repository ?? const ReviewRepository();

  final ReviewRepository _repository;

  final Set<String> _reviewedOrderIds = <String>{};
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _lastBuyerId;
  bool _isDisposed = false;

  Set<String> get reviewedOrderIds => Set.unmodifiable(_reviewedOrderIds);
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  bool isOrderReviewed(String orderId) => _reviewedOrderIds.contains(orderId);

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotify();
  }

  /// Menghapus seluruh state privat dari memori saat pengguna logout/ganti akun (SEC-13).
  void clearState() {
    _reviewedOrderIds.clear();
    _isSubmitting = false;
    _errorMessage = null;
    _lastBuyerId = null;
    _safeNotify();
  }

  Future<void> loadReviewedOrders(String buyerId) async {
    final trimmedId = buyerId.trim();
    if (trimmedId.isEmpty) return;
    if (_lastBuyerId != null && _lastBuyerId != trimmedId) {
      _reviewedOrderIds.clear();
    }
    _lastBuyerId = trimmedId;

    try {
      final ids = await _repository.fetchReviewedOrderIds(trimmedId);
      _reviewedOrderIds
        ..clear()
        ..addAll(ids);
      _safeNotify();
    } catch (_) {
      // Status ulasan bersifat pendamping; jangan blokir daftar koleksi saat offline.
    }
  }

  Future<bool> checkOrderReviewed(String orderId) async {
    if (_reviewedOrderIds.contains(orderId)) return true;
    try {
      final reviewed = await _repository.hasReviewedOrder(orderId);
      if (reviewed) {
        _reviewedOrderIds.add(orderId);
        _safeNotify();
      }
      return reviewed;
    } catch (_) {
      return false;
    }
  }

  Future<ReviewModel?> submitReview({
    required String artworkId,
    required String orderId,
    required String buyerId,
    required int rating,
    required String comment,
  }) async {
    if (_isSubmitting) return null;

    if (rating < 1 || rating > 5) {
      _errorMessage = 'Rating wajib dipilih antara 1 sampai 5 bintang.';
      _safeNotify();
      return null;
    }
    final trimmed = comment.trim();
    if (trimmed.length < AppConstants.minReviewCommentLength) {
      _errorMessage = 'Komentar ulasan wajib diisi minimal '
          '${AppConstants.minReviewCommentLength} karakter.';
      _safeNotify();
      return null;
    }
    if (trimmed.length > maxReviewCommentLength) {
      _errorMessage =
          'Komentar ulasan maksimal $maxReviewCommentLength karakter.';
      _safeNotify();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final review = await _repository.submitReview(
        artworkId: artworkId,
        orderId: orderId,
        buyerId: buyerId,
        rating: rating,
        comment: trimmed,
      );
      _reviewedOrderIds.add(orderId);
      return review;
    } catch (error) {
      if (_repository.isDuplicateReviewError(error)) {
        _reviewedOrderIds.add(orderId);
      }
      _errorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _isSubmitting = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
