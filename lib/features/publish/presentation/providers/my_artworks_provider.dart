import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/artwork_model.dart';
import '../../data/publish_repository.dart';

/// State management halaman "Karyaku" (FR-15): memuat daftar karya kreator,
/// edit metadata (harga terkunci jika `sold_out`), dan arsipkan/aktifkan kembali.
class MyArtworksProvider extends ChangeNotifier {
  MyArtworksProvider({PublishRepository? repository})
      : _repository = repository ?? const PublishRepository();

  final PublishRepository _repository;

  List<ArtworkModel> _artworks = const [];
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  String? _activeCreatorId;

  List<ArtworkModel> get artworks => _artworks;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;

  Future<void> loadMyArtworks(String creatorId) async {
    _activeCreatorId = creatorId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _artworks = await _repository.fetchMyArtworks(creatorId);
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final creatorId = _activeCreatorId;
    if (creatorId == null || creatorId.trim().isEmpty) return;
    await loadMyArtworks(creatorId);
  }

  Future<ArtworkModel?> updateMetadata({
    required ArtworkModel artwork,
    required String title,
    required String description,
    required int price,
  }) async {
    if (_isUpdating) return null;

    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    if (trimmedTitle.length < 3 || trimmedTitle.length > 100) {
      _actionErrorMessage = 'Judul karya harus terdiri dari 3–100 karakter.';
      notifyListeners();
      return null;
    }
    if (trimmedDescription.length < 10) {
      _actionErrorMessage = 'Deskripsi karya minimal 10 karakter.';
      notifyListeners();
      return null;
    }
    if (trimmedDescription.length > PublishRepository.maxDescriptionLength) {
      _actionErrorMessage = 'Deskripsi karya maksimal 5.000 karakter.';
      notifyListeners();
      return null;
    }
    if (artwork.isSoldOut && price != artwork.price) {
      _actionErrorMessage = 'Harga karya berstatus Sold Out tidak dapat diubah.';
      notifyListeners();
      return null;
    }
    if (!artwork.isSoldOut) {
      if (artwork.licenseEnum == LicenseType.personal && price != 0) {
        _actionErrorMessage =
            'Karya dengan lisensi Personal wajib memiliki harga Rp 0.';
        notifyListeners();
        return null;
      }
      if (artwork.licenseEnum.isPaid &&
          price < AppConstants.minPaidArtworkPrice) {
        _actionErrorMessage =
            'Harga untuk lisensi ${artwork.licenseEnum.shortLabel} minimal Rp 1.000.';
        notifyListeners();
        return null;
      }
      if (artwork.licenseEnum.isPaid &&
          price > PublishRepository.maxArtworkPrice) {
        _actionErrorMessage = 'Harga karya maksimal Rp 100.000.000.';
        notifyListeners();
        return null;
      }
    }

    _isUpdating = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final effectivePrice = artwork.isSoldOut ? artwork.price : price;
      final updated = await _repository.updateArtworkMetadata(
        artwork.id,
        trimmedTitle,
        trimmedDescription,
        effectivePrice,
      );
      _replaceArtwork(updated);
      return updated;
    } catch (error) {
      _actionErrorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  Future<ArtworkModel?> toggleArchiveStatus(ArtworkModel artwork) async {
    if (_isUpdating) return null;

    if (artwork.isSoldOut) {
      _actionErrorMessage =
          'Karya berstatus Sold Out tidak dapat diarsipkan atau diaktifkan kembali.';
      notifyListeners();
      return null;
    }

    final nextStatus =
        artwork.isArchived ? ArtworkStatus.active : ArtworkStatus.archived;

    _isUpdating = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.toggleArchiveStatus(
        artwork.id,
        nextStatus,
      );
      _replaceArtwork(updated);
      return updated;
    } catch (error) {
      _actionErrorMessage = _repository.mapErrorMessage(error);
      return null;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    notifyListeners();
  }

  /// Menghapus daftar karya & status sesi saat logout/ganti akun (SEC-13).
  void clearState() {
    _artworks = const [];
    _isLoading = false;
    _isUpdating = false;
    _errorMessage = null;
    _actionErrorMessage = null;
    _activeCreatorId = null;
    notifyListeners();
  }

  void _replaceArtwork(ArtworkModel updated) {
    _artworks = _artworks
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
  }
}
