import 'package:flutter/foundation.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../models/artwork_model.dart';
import '../../data/publish_repository.dart';

/// State management proses publikasi karya 3 tahap (upload pratinjau, file asli, simpan katalog).
class PublishProvider extends ChangeNotifier {
  PublishProvider({PublishRepository? repository})
      : _repository = repository ?? const PublishRepository();

  final PublishRepository _repository;

  bool _isSubmitting = false;
  double _uploadProgress = 0.0;
  String? _uploadStepLabel;
  String? _errorMessage;
  bool _isCheckingQris = false;
  bool? _hasCreatorQris;
  ArtworkModel? _lastPublishedArtwork;

  bool get isSubmitting => _isSubmitting;
  double get uploadProgress => _uploadProgress;
  String? get uploadStepLabel => _uploadStepLabel;
  String? get errorMessage => _errorMessage;
  bool get isCheckingQris => _isCheckingQris;
  bool? get hasCreatorQris => _hasCreatorQris;
  ArtworkModel? get lastPublishedArtwork => _lastPublishedArtwork;

  /// Memeriksa status QRIS kreator agar form dapat memberi peringatan jika memilih lisensi berbayar.
  Future<bool> checkCreatorQris(String userId) async {
    _isCheckingQris = true;
    notifyListeners();

    try {
      final hasQris = await _repository.hasCreatorQris(userId);
      _hasCreatorQris = hasQris;
      return hasQris;
    } catch (_) {
      return _hasCreatorQris ?? false;
    } finally {
      _isCheckingQris = false;
      notifyListeners();
    }
  }

  /// Menjalankan publikasi karya 3 tahap sambil memancarkan progres bertahap ke UI.
  Future<ArtworkModel?> publishArtwork({
    required String creatorId,
    required String title,
    required String description,
    required ArtworkCategory category,
    required LicenseType licenseType,
    required int price,
    required PublishMediaFile preview,
    required PublishMediaFile asset,
    String? city,
    double? latitude,
    double? longitude,
  }) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _uploadProgress = 0.0;
    _uploadStepLabel = PublishRepository.stepUploadingPreview;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.publishArtwork(
        creatorId: creatorId,
        title: title,
        description: description,
        category: category,
        licenseType: licenseType,
        price: price,
        preview: preview,
        asset: asset,
        city: city,
        latitude: latitude,
        longitude: longitude,
        onProgress: (progress, stepLabel) {
          _uploadProgress = progress.clamp(0.0, 1.0);
          _uploadStepLabel = stepLabel;
          notifyListeners();
        },
      );
      _lastPublishedArtwork = created;
      _uploadProgress = 1.0;
      return created;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
      _uploadProgress = 0.0;
      _uploadStepLabel = null;
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void resetProgress() {
    _uploadProgress = 0.0;
    _uploadStepLabel = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Menghapus seluruh state privat sesi kreator saat logout/ganti akun (SEC-13).
  void clearState() {
    _isSubmitting = false;
    _uploadProgress = 0.0;
    _uploadStepLabel = null;
    _errorMessage = null;
    _isCheckingQris = false;
    _hasCreatorQris = null;
    _lastPublishedArtwork = null;
    notifyListeners();
  }
}
