import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/auth_repository.dart';

/// State management autentikasi Rupaka (Screen -> AuthProvider -> AuthRepository).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? const AuthRepository() {
    _currentUser = _repository.currentUser;
    _authSubscription = _repository.authStateChanges.listen(_onAuthStateChanged);
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;

  User? _currentUser;
  bool _isInitializing = true;
  bool _hasSeenWelcome = false;
  bool _isLoading = false;
  OAuthProvider? _oauthLoadingProvider;
  String? _errorMessage;
  String? _infoMessage;

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isInitializing => _isInitializing;
  bool get hasSeenWelcome => _hasSeenWelcome;
  bool get isLoading => _isLoading;
  OAuthProvider? get oauthLoadingProvider => _oauthLoadingProvider;
  bool get isAnyBusy => _isLoading || _oauthLoadingProvider != null;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  Future<void> initialize() async {
    _hasSeenWelcome = await _repository.hasSeenWelcome();
    _currentUser = _repository.currentUser;
    _isInitializing = false;
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    if (_hasSeenWelcome) return;
    _hasSeenWelcome = true;
    await _repository.markWelcomeSeen();
    notifyListeners();
  }

  void clearMessages() {
    if (_errorMessage == null && _infoMessage == null) return;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (isAnyBusy) return false;
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      _currentUser = await _repository.signInWithEmail(
        email: email,
        password: password,
      );
      return _currentUser != null;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    if (isAnyBusy) return false;
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final result = await _repository.signUpWithEmail(
        email: email,
        password: password,
        fullName: fullName,
        username: username,
      );
      _currentUser = result.requiresEmailVerification ? null : result.user;
      if (result.requiresEmailVerification) {
        _infoMessage =
            'Akun berhasil dibuat. Periksa kotak masuk email Anda untuk konfirmasi sebelum masuk.';
      }
      return true;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithOAuth(OAuthProvider provider) async {
    if (isAnyBusy) return false;
    _oauthLoadingProvider = provider;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final launched = await _repository.signInWithOAuth(provider);
      if (!launched) {
        _errorMessage =
            'Gagal membuka halaman autentikasi. Coba ulangi beberapa saat lagi.';
      }
      return launched;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
      return false;
    } finally {
      _oauthLoadingProvider = null;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _currentUser = null;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _onAuthStateChanged(AuthState state) {
    final hadUser = _currentUser != null;
    _currentUser = state.session?.user;
    if (_currentUser != null) {
      _errorMessage = null;
      _oauthLoadingProvider = null;
    } else if (hadUser || state.event == AuthChangeEvent.signedOut) {
      unawaited(_repository.clearPrivateLocalCache());
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
