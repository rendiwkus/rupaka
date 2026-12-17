import 'package:material_ui/material_ui.dart';

import '../../../../models/order_model.dart';
import '../../data/collection_repository.dart';

/// State management Koleksi Saya, unduh file asli (RLS + Signed URL 60 detik),
/// dan sinkronisasi Sertifikat Lisensi Offline (`rupaka_offline_certs_v1`) (T23–T24).
class CollectionProvider extends ChangeNotifier {
  CollectionProvider({CollectionRepository? repository})
      : _repository = repository ?? const CollectionRepository();

  final CollectionRepository _repository;

  List<OrderModel> _items = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  bool _isOffline = false;
  String? _downloadingOrderId;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _lastBuyerId;
  String? _lastBuyerName;
  bool _isDisposed = false;

  List<OrderModel> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isOffline => _isOffline;
  String? get downloadingOrderId => _downloadingOrderId;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  bool isDownloadingOrder(String orderId) => _downloadingOrderId == orderId;

  Future<void> loadCollection(
    String buyerId, {
    String? fallbackBuyerName,
    bool showLoading = true,
  }) async {
    final trimmedId = buyerId.trim();
    if (trimmedId.isEmpty) {
      _items = const [];
      _isOffline = false;
      _errorMessage = 'Sesi pengguna tidak ditemukan. Silakan masuk kembali.';
      _isLoading = false;
      _safeNotify();
      return;
    }

    if (_lastBuyerId != null && _lastBuyerId != trimmedId) {
      _items = const [];
      _hasLoaded = false;
    }
    _lastBuyerId = trimmedId;
    if (fallbackBuyerName != null && fallbackBuyerName.trim().isNotEmpty) {
      _lastBuyerName = fallbackBuyerName.trim();
    }
    _errorMessage = null;
    if (showLoading) {
      _isLoading = true;
      _safeNotify();
    }

    try {
      final fetched = await _repository.fetchMyCollection(trimmedId);
      _items = fetched;
      _isOffline = false;
      _hasLoaded = true;
      _errorMessage = null;

      try {
        final snapshots = fetched
            .map(
              (order) => OfflineCertificate.fromOrder(
                order,
                fallbackBuyerName: _lastBuyerName,
              ),
            )
            .toList();
        await _repository.saveOfflineCertificates(snapshots);
      } catch (_) {
        // Kegagalan menulis cache lokal tidak boleh memblokir tampilan data online.
      }
    } catch (error) {
      if (_repository.isOfflineError(error)) {
        final cached = await _repository.loadOfflineCertificates(
          buyerId: trimmedId,
        );
        _isOffline = true;
        _hasLoaded = true;
        if (cached.isNotEmpty) {
          _items = cached
              .map((cert) => cert.toOrderModel(buyerId: trimmedId))
              .toList();
          _errorMessage = null;
        } else {
          _items = const [];
          _errorMessage =
              'Anda sedang offline dan belum ada sertifikat lisensi tersimpan di perangkat ini.';
        }
      } else {
        _isOffline = false;
        _errorMessage = _repository.mapErrorMessage(error);
      }
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> refresh() async {
    final buyerId = _lastBuyerId;
    if (buyerId == null || buyerId.isEmpty) return;
    await loadCollection(
      buyerId,
      fallbackBuyerName: _lastBuyerName,
      showLoading: false,
    );
  }

  Future<String?> requestDownloadUrl({
    required String orderId,
    required String artworkId,
  }) async {
    if (_isOffline) {
      _actionErrorMessage = 'Unduh file asli memerlukan koneksi internet.';
      _safeNotify();
      return null;
    }
    if (artworkId.trim().isEmpty) {
      _actionErrorMessage =
          'ID karya tidak tersedia. Muat ulang koleksi saat online.';
      _safeNotify();
      return null;
    }
    if (_downloadingOrderId != null) return null;

    _downloadingOrderId = orderId;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      return await _repository.getSecureDownloadUrl(artworkId);
    } catch (error) {
      _actionErrorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _downloadingOrderId = null;
      _safeNotify();
    }
  }

  Future<List<OfflineCertificate>> loadOfflineCertificates({String? buyerId}) {
    return _repository.loadOfflineCertificates(buyerId: buyerId);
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
