import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/order_model.dart';
import '../../data/orders_collection_helpers.dart';
import '../../data/orders_repository.dart';

/// State management Pesanan Masuk kreator & verifikasi RPC (T21–T22).
class IncomingOrdersProvider extends ChangeNotifier {
  IncomingOrdersProvider({OrdersRepository? repository})
      : _repository = repository ?? const OrdersRepository();

  static const List<String> validFilters = [
    'all',
    'pending',
    'approved',
    'rejected',
  ];

  final OrdersRepository _repository;

  List<OrderModel> _orders = const [];
  String _statusFilter = 'all';
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _processingOrderId;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _lastCreatorId;
  bool _isDisposed = false;

  List<OrderModel> get orders => List.unmodifiable(_orders);
  String get statusFilter => _statusFilter;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get processingOrderId => _processingOrderId;
  bool get isProcessingAny => _processingOrderId != null;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  bool isProcessingOrder(String orderId) => _processingOrderId == orderId;

  List<OrderModel> get filteredOrders {
    if (_statusFilter == 'all') return List.unmodifiable(_orders);
    return List.unmodifiable(
      _orders.where((order) => order.status == _statusFilter),
    );
  }

  int countForFilter(String filter) {
    if (filter == 'all') return _orders.length;
    return _orders.where((order) => order.status == filter).length;
  }

  void setStatusFilter(String filter) {
    if (!validFilters.contains(filter) || _statusFilter == filter) return;
    _statusFilter = filter;
    _safeNotify();
  }

  /// Menghapus seluruh state privat dari memori saat pengguna logout/ganti akun (SEC-13).
  void clearState() {
    _orders = const [];
    _statusFilter = 'all';
    _isLoading = false;
    _hasLoaded = false;
    _processingOrderId = null;
    _errorMessage = null;
    _actionErrorMessage = null;
    _lastCreatorId = null;
    _safeNotify();
  }

  Future<void> loadOrders(String creatorId, {bool showLoading = true}) async {
    final trimmedId = creatorId.trim();
    if (trimmedId.isEmpty) {
      _orders = const [];
      _errorMessage = 'Sesi pengguna tidak ditemukan. Silakan masuk kembali.';
      _isLoading = false;
      _safeNotify();
      return;
    }

    if (_lastCreatorId != null && _lastCreatorId != trimmedId) {
      _orders = const [];
      _hasLoaded = false;
    }
    _lastCreatorId = trimmedId;
    _errorMessage = null;
    if (showLoading) {
      _isLoading = true;
      _safeNotify();
    }

    try {
      _orders = await _repository.fetchIncomingOrders(trimmedId);
      _hasLoaded = true;
      _errorMessage = null;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  Future<void> refresh() async {
    final creatorId = _lastCreatorId;
    if (creatorId == null || creatorId.isEmpty) return;
    await loadOrders(creatorId, showLoading: false);
  }

  Future<OrderModel?> approveOrder(String orderId) async {
    if (_processingOrderId != null) return null;
    _processingOrderId = orderId;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final previous = _findById(orderId);
      final updated = await _repository.approveOrder(orderId);
      final merged = _mergeMetadata(previous: previous, updated: updated);
      final isExclusive =
          merged.artworkLicenseType == LicenseType.exclusive.value;

      _orders = _orders.map((order) {
        if (order.id == orderId) {
          return isExclusive
              ? merged.copyWith(artworkStatus: ArtworkStatus.soldOut.value)
              : merged;
        }
        if (isExclusive &&
            order.artworkId == merged.artworkId &&
            order.isPending) {
          return order.copyWith(
            status: OrderStatus.rejected.value,
            rejectionReason:
                'Karya eksklusif telah terjual kepada pembeli lain',
            verifiedAt: merged.verifiedAt,
            artworkStatus: ArtworkStatus.soldOut.value,
          );
        }
        return order;
      }).toList();

      _safeNotify();
      await _silentRefresh();
      return merged;
    } catch (error) {
      _actionErrorMessage = _repository.mapErrorMessage(error);
      if (!isLikelyOfflineError(error)) {
        await _silentRefresh();
      }
      return null;
    } finally {
      _processingOrderId = null;
      _safeNotify();
    }
  }

  Future<OrderModel?> rejectOrder(String orderId, String reason) async {
    if (_processingOrderId != null) return null;
    final trimmed = reason.trim();
    if (trimmed.length < AppConstants.minRejectionReasonLength) {
      _actionErrorMessage = 'Alasan penolakan wajib diisi minimal '
          '${AppConstants.minRejectionReasonLength} karakter.';
      _safeNotify();
      return null;
    }
    if (trimmed.length > maxRejectionReasonLength) {
      _actionErrorMessage =
          'Alasan penolakan maksimal $maxRejectionReasonLength karakter.';
      _safeNotify();
      return null;
    }

    _processingOrderId = orderId;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final previous = _findById(orderId);
      final updated = await _repository.rejectOrder(orderId, trimmed);
      final merged = _mergeMetadata(previous: previous, updated: updated);

      _orders = _orders
          .map((order) => order.id == orderId ? merged : order)
          .toList();

      _safeNotify();
      await _silentRefresh();
      return merged;
    } catch (error) {
      _actionErrorMessage = _repository.mapErrorMessage(error);
      if (!isLikelyOfflineError(error)) {
        await _silentRefresh();
      }
      return null;
    } finally {
      _processingOrderId = null;
      _safeNotify();
    }
  }

  Future<void> _silentRefresh() async {
    final creatorId = _lastCreatorId;
    if (creatorId == null || creatorId.isEmpty) return;
    try {
      _orders = await _repository.fetchIncomingOrders(creatorId);
    } catch (_) {
      // Abaikan error refresh pasca-RPC agar konfirmasi sukses & state lokal tetap terjaga.
    }
  }

  OrderModel? _findById(String orderId) {
    for (final order in _orders) {
      if (order.id == orderId) return order;
    }
    return null;
  }

  OrderModel _mergeMetadata({
    required OrderModel? previous,
    required OrderModel updated,
  }) {
    if (previous == null) return updated;
    return previous.copyWith(
      status: updated.status,
      licenseCode: updated.licenseCode ?? previous.licenseCode,
      rejectionReason: updated.rejectionReason ?? previous.rejectionReason,
      verifiedAt: updated.verifiedAt ?? previous.verifiedAt,
    );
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
