import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/local_notification_service.dart';
import '../../../../core/services/media_picker_service.dart';
import '../../../../models/artwork_model.dart';
import '../../../../models/order_model.dart';
import '../../data/detail_checkout_repository.dart';
import 'artwork_detail_provider.dart';

/// State management Checkout QRIS & Unggah Bukti Pembayaran (T19 & T20).
class CheckoutProvider extends ChangeNotifier {
  CheckoutProvider({
    required this.artwork,
    this.qrisSignedUrl,
    DetailCheckoutRepository? repository,
    MediaPickerService? mediaPickerService,
    NotificationPermissionRequester? requestNotificationPermission,
    TransactionNotificationSender? sendNotification,
  })  : _repository = repository ?? const DetailCheckoutRepository(),
        _mediaPickerService = mediaPickerService ?? MediaPickerService(),
        _requestNotificationPermission = requestNotificationPermission ??
            LocalNotificationService.instance.requestPermissionIfNeeded,
        _sendNotification = sendNotification ??
            LocalNotificationService.instance.showTransactionNotification;

  final ArtworkModel artwork;
  final String? qrisSignedUrl;
  final DetailCheckoutRepository _repository;
  final MediaPickerService _mediaPickerService;
  final NotificationPermissionRequester _requestNotificationPermission;
  final TransactionNotificationSender _sendNotification;

  PickedMediaFile? _selectedProof;
  bool _isPickingImage = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  OrderModel? _submittedOrder;

  PickedMediaFile? get selectedProof => _selectedProof;
  bool get isPickingImage => _isPickingImage;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  OrderModel? get submittedOrder => _submittedOrder;

  bool get hasCreatorQris {
    final path = artwork.creatorQrisImageUrl?.trim() ?? '';
    final signed = qrisSignedUrl?.trim() ?? '';
    return path.isNotEmpty && signed.isNotEmpty;
  }

  bool get canCheckout => artwork.isActive && hasCreatorQris;
  bool get canSubmit => canCheckout && _selectedProof != null && !_isSubmitting;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> pickProofImage(ImageSource source) async {
    if (_isPickingImage || _isSubmitting) return;
    _isPickingImage = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final picked = await _mediaPickerService.pickImage(source: source);
      if (picked != null) {
        _selectedProof = picked;
      }
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isPickingImage = false;
      notifyListeners();
    }
  }

  void clearSelectedProof() {
    _selectedProof = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<OrderModel?> submitPaymentProof() async {
    final proof = _selectedProof;
    if (!canCheckout || proof == null || _isSubmitting) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final order = await _repository.submitPaidOrder(
        artwork: artwork,
        proofImage: proof.file,
        proofFileName: proof.fileName,
      );
      _submittedOrder = order;
      await _notifyProofSubmitted(order);
      return order;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _notifyProofSubmitted(OrderModel order) async {
    try {
      final granted = await _requestNotificationPermission();
      if (!granted) return;

      await _sendNotification(
        id: order.id.hashCode & 0x7fffffff,
        title: 'Bukti Pembayaran Terkirim',
        body:
            'Bukti transfer untuk "${artwork.title}" telah dikirim dan menunggu verifikasi kreator.',
        payload: order.id,
      );
    } catch (_) {
      // Penolakan izin atau kegagalan notifikasi tidak boleh menggagalkan checkout.
    }
  }
}
