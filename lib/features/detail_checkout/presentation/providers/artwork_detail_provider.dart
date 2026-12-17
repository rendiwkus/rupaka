import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../models/artwork_model.dart';
import '../../../../models/order_model.dart';
import '../../../../models/review_model.dart';
import '../../data/detail_checkout_repository.dart';

typedef NotificationPermissionRequester = Future<bool> Function();
typedef TransactionNotificationSender = Future<void> Function({
  required int id,
  required String title,
  required String body,
  String? payload,
});

/// State management Detail Karya, Watermark, Klaim Gratis (RPC),
/// Rekomendasi Berbayar Kreator, dan Notifikasi Lokal (T16, T17, T18, T20).
class ArtworkDetailProvider extends ChangeNotifier {
  ArtworkDetailProvider({
    DetailCheckoutRepository? repository,
    NotificationPermissionRequester? requestNotificationPermission,
    TransactionNotificationSender? sendNotification,
  })  : _repository = repository ?? const DetailCheckoutRepository(),
        _requestNotificationPermission = requestNotificationPermission ??
            LocalNotificationService.instance.requestPermissionIfNeeded,
        _sendNotification = sendNotification ??
            LocalNotificationService.instance.showTransactionNotification;

  final DetailCheckoutRepository _repository;
  final NotificationPermissionRequester _requestNotificationPermission;
  final TransactionNotificationSender _sendNotification;

  bool _isLoading = false;
  bool _isClaiming = false;
  String? _errorMessage;
  String? _claimErrorMessage;

  ArtworkModel? _artwork;
  String? _creatorAvatarSignedUrl;
  String? _creatorQrisSignedUrl;
  OrderModel? _userOrder;
  List<ReviewModel> _reviews = const [];
  List<ArtworkModel> _paidRecommendations = const [];

  bool get isLoading => _isLoading;
  bool get isClaiming => _isClaiming;
  String? get errorMessage => _errorMessage;
  String? get claimErrorMessage => _claimErrorMessage;

  ArtworkModel? get artwork => _artwork;
  String? get creatorAvatarSignedUrl => _creatorAvatarSignedUrl;
  String? get creatorQrisSignedUrl => _creatorQrisSignedUrl;
  OrderModel? get userOrder => _userOrder;
  List<ReviewModel> get reviews => _reviews;
  List<ArtworkModel> get paidRecommendations => _paidRecommendations;

  String? get currentUserId => _repository.currentUserId;

  bool get isOwner {
    final art = _artwork;
    final uid = currentUserId;
    return art != null && uid != null && art.creatorId == uid;
  }

  bool get hasApprovedOrder => _userOrder?.isApproved ?? false;
  bool get hasPendingOrder => _userOrder?.isPending ?? false;
  bool get hasRejectedOrder => _userOrder?.isRejected ?? false;

  /// Watermark diagonal wajib aktif pada karya non-personal yang belum dimiliki pembeli
  /// dan bukan milik kreator sendiri.
  bool get shouldShowWatermark {
    final art = _artwork;
    if (art == null) return false;
    return art.licenseType != LicenseType.personal.value &&
        !isOwner &&
        !hasApprovedOrder;
  }

  bool get hasCreatorQris {
    final path = _artwork?.creatorQrisImageUrl?.trim() ?? '';
    final signed = _creatorQrisSignedUrl?.trim() ?? '';
    return path.isNotEmpty && signed.isNotEmpty;
  }

  double? get averageRating {
    if (_reviews.isEmpty) return null;
    final total = _reviews.fold<int>(0, (sum, item) => sum + item.rating);
    return total / _reviews.length;
  }

  Future<void> loadDetail(String artworkId) async {
    _isLoading = true;
    _errorMessage = null;
    _claimErrorMessage = null;
    notifyListeners();

    try {
      final uid = currentUserId;
      final results = await Future.wait<Object?>([
        _repository.fetchArtworkDetail(artworkId),
        uid != null
            ? _repository.fetchUserOrderStatus(artworkId, uid)
            : Future<OrderModel?>.value(null),
        _repository.fetchArtworkReviews(artworkId),
      ]);

      final bundle = results[0]! as ArtworkDetailBundle;
      final order = results[1] as OrderModel?;
      final reviews = results[2]! as List<ReviewModel>;

      _artwork = bundle.artwork;
      _creatorAvatarSignedUrl = bundle.creatorAvatarSignedUrl;
      _creatorQrisSignedUrl = bundle.creatorQrisSignedUrl;
      _userOrder = order;
      _reviews = reviews;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// T18 & T20: Klaim karya gratis via RPC `claim_free_artwork`, muat rekomendasi
  /// karya berbayar kreator (maks 4), lalu kirim notifikasi lokal non-blokir.
  Future<OrderModel?> claimFreeArtwork() async {
    final art = _artwork;
    if (art == null || _isClaiming) return null;

    _isClaiming = true;
    _claimErrorMessage = null;
    notifyListeners();

    try {
      final order = await _repository.claimFreeArtwork(art.id);
      _userOrder = order;

      try {
        _paidRecommendations =
            await _repository.fetchCreatorPaidRecommendations(
          creatorId: art.creatorId,
          excludeArtworkId: art.id,
        );
      } catch (_) {
        _paidRecommendations = const [];
      }

      await _notifyClaimSuccess(art, order);
      return order;
    } catch (error) {
      _claimErrorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _isClaiming = false;
      notifyListeners();
    }
  }

  void markPendingOrder(OrderModel order) {
    _userOrder = order;
    notifyListeners();
  }

  Future<void> _notifyClaimSuccess(
    ArtworkModel artwork,
    OrderModel order,
  ) async {
    try {
      final granted = await _requestNotificationPermission();
      if (!granted) return;

      final code = order.licenseCode ?? '-';
      await _sendNotification(
        id: artwork.id.hashCode & 0x7fffffff,
        title: 'Klaim Karya Berhasil',
        body: '${artwork.title} berhasil diklaim. Kode Lisensi: $code',
        payload: order.id,
      );
    } catch (_) {
      // Penolakan izin atau kegagalan notifikasi tidak boleh membatalkan klaim.
    }
  }
}
