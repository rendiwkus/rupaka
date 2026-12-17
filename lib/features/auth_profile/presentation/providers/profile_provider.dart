import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/services/media_picker_service.dart';
import '../../../../models/profile_model.dart';
import '../../data/profile_repository.dart';

/// State management profil pengguna, unggah avatar, dan pengaturan QRIS kreator.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider({
    ProfileRepository? repository,
    MediaPickerService? mediaPicker,
  })  : _repository = repository ?? const ProfileRepository(),
        _mediaPicker = mediaPicker ?? MediaPickerService();

  final ProfileRepository _repository;
  final MediaPickerService _mediaPicker;

  ProfileModel? _profile;
  PickedMediaFile? _pendingQrisFile;
  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  bool _isUploadingQris = false;
  String? _errorMessage;
  String? _actionError;

  ProfileModel? get profile => _profile;
  PickedMediaFile? get pendingQrisFile => _pendingQrisFile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isUploadingAvatar => _isUploadingAvatar;
  bool get isUploadingQris => _isUploadingQris;
  bool get isAnyBusy =>
      _isLoading || _isSaving || _isUploadingAvatar || _isUploadingQris;
  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  Future<void> loadProfile(String userId) async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.fetchProfile(userId);
      if (_profile == null) {
        _errorMessage = 'Data profil akun belum ditemukan.';
      }
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String userId,
    required String fullName,
    required String username,
    required String bio,
    String? city,
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      _profile = await _repository.updateProfile(
        userId: userId,
        fullName: fullName,
        username: username,
        bio: bio,
        city: city,
      );
      return true;
    } catch (error) {
      _actionError = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Memilih foto avatar via `MediaPickerService` (<= 5 MB) lalu mengunggah ke `avatars/{uid}/`.
  Future<bool> pickAndUploadAvatar({
    required String userId,
    required ImageSource source,
  }) async {
    if (_isUploadingAvatar) return false;
    _actionError = null;

    try {
      final picked = await _mediaPicker.pickImage(source: source);
      if (picked == null) return false;

      _isUploadingAvatar = true;
      notifyListeners();

      _profile = await _repository.uploadAvatar(
        userId: userId,
        media: picked,
      );
      return true;
    } catch (error) {
      _actionError = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _isUploadingAvatar = false;
      notifyListeners();
    }
  }

  /// Memilih gambar QRIS (<= 5 MB) untuk pratinjau lokal sebelum disimpan.
  Future<bool> pickQrisImage({required ImageSource source}) async {
    _actionError = null;
    try {
      final picked = await _mediaPicker.pickImage(
        source: source,
        imageQuality: 95,
      );
      if (picked == null) return false;
      _pendingQrisFile = picked;
      notifyListeners();
      return true;
    } catch (error) {
      _actionError = _repository.mapErrorMessage(error);
      notifyListeners();
      return false;
    }
  }

  /// Menyimpan gambar QRIS yang dipilih ke bucket privat `rupaka-media/qris/{uid}/`.
  Future<bool> saveSelectedQris(String userId) async {
    final file = _pendingQrisFile;
    if (file == null || _isUploadingQris) return false;

    _isUploadingQris = true;
    _actionError = null;
    notifyListeners();

    try {
      _profile = await _repository.uploadQris(
        userId: userId,
        media: file,
      );
      _pendingQrisFile = null;
      return true;
    } catch (error) {
      _actionError = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _isUploadingQris = false;
      notifyListeners();
    }
  }

  void clearPendingQris() {
    if (_pendingQrisFile == null) return;
    _pendingQrisFile = null;
    notifyListeners();
  }

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  /// Reset seluruh state profil saat pengguna keluar agar tidak terbawa ke sesi akun berikutnya.
  void clearState() {
    _profile = null;
    _pendingQrisFile = null;
    _isLoading = false;
    _isSaving = false;
    _isUploadingAvatar = false;
    _isUploadingQris = false;
    _errorMessage = null;
    _actionError = null;
    notifyListeners();
  }
}
