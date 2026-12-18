import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/constants/app_constants.dart';

/// Hasil registrasi email agar UI tahu apakah sesi langsung aktif atau menunggu verifikasi email.
class AuthSignUpResult {
  const AuthSignUpResult({
    required this.user,
    required this.requiresEmailVerification,
  });

  final User? user;
  final bool requiresEmailVerification;
}

/// Repository autentikasi Rupaka (Email/Password & OAuth Google/Facebook).
/// Seluruh akses `Supabase.instance.client.auth` diisolasi di kelas ini.
class AuthRepository {
  const AuthRepository();

  static final Set<OAuthProvider> supportedOAuthProviders = {
    OAuthProvider.google,
    OAuthProvider.facebook,
  };

  User? get currentUser {
    if (!SupabaseConfig.isInitialized) return null;
    return SupabaseConfig.client.auth.currentUser;
  }

  Stream<AuthState> get authStateChanges {
    if (!SupabaseConfig.isInitialized) {
      return const Stream<AuthState>.empty();
    }
    return SupabaseConfig.client.auth.onAuthStateChange;
  }

  Future<bool> hasSeenWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.prefWelcomeSeenKey) ?? false;
  }

  Future<void> markWelcomeSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefWelcomeSeenKey, true);
  }

  Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await SupabaseConfig.client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return response.user;
  }

  Future<AuthSignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    final normalizedUsername = username
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]'), '');

    final response = await SupabaseConfig.client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: AppConstants.oauthRedirectUrl,
      data: {
        'full_name': fullName.trim(),
        'username': normalizedUsername,
      },
    );

    return AuthSignUpResult(
      user: response.user,
      requiresEmailVerification: response.session == null,
    );
  }

  /// Login/daftar cepat lewat OAuth Google atau Facebook (tanpa Apple).
  /// Menggunakan `LaunchMode.externalApplication` di Android agar tidak diblokir
  /// Google (`disallowed_useragent`) dan `prompt=select_account` agar mudah ganti akun saat demo.
  Future<bool> signInWithOAuth(OAuthProvider provider) async {
    if (!supportedOAuthProviders.contains(provider)) {
      throw const AuthException(
        'Metode masuk hanya mendukung Email, Google, dan Facebook.',
      );
    }

    return SupabaseConfig.client.auth.signInWithOAuth(
      provider,
      redirectTo: kIsWeb ? null : AppConstants.oauthRedirectUrl,
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      queryParams: provider == OAuthProvider.google
          ? const {'prompt': 'select_account'}
          : null,
    );
  }

  /// Menghapus cache privat pengguna (draf Publish & sertifikat lisensi offline)
  /// agar data akun sebelumnya tidak bocor ke akun lain di perangkat yang sama (Task U03).
  Future<void> clearPrivateLocalCache() async {
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(AppConstants.prefPublishDraftKey),
      prefs.remove(AppConstants.prefOfflineCertsKey),
    ]);
  }

  Future<void> signOut() async {
    try {
      if (SupabaseConfig.isInitialized) {
        await SupabaseConfig.client.auth.signOut();
      }
    } finally {
      await clearPrivateLocalCache();
    }
  }

  /// Mengubah error autentikasi Supabase/jaringan menjadi pesan Bahasa Indonesia ramah.
  String mapErrorMessage(Object error) {
    if (error is StateError) {
      return error.message;
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid_credentials')) {
        return 'Email atau kata sandi tidak sesuai. Periksa kembali lalu coba lagi.';
      }
      if (msg.contains('user already registered') ||
          msg.contains('already exists')) {
        return 'Email ini sudah terdaftar. Silakan masuk dengan akun Anda.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email Anda belum diverifikasi. Periksa kotak masuk atau folder spam.';
      }
      if (msg.contains('password') && msg.contains('6')) {
        return 'Kata sandi minimal terdiri dari 6 karakter.';
      }
      if (msg.contains('rate limit') || msg.contains('too many requests')) {
        return 'Terlalu banyak percobaan dalam waktu singkat. Coba lagi beberapa saat.';
      }
      if (msg.contains('network') || msg.contains('socket')) {
        return 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      }
      if (msg.contains('provider is not enabled')) {
        return 'Penyedia login OAuth ini belum diaktifkan di konfigurasi Supabase.';
      }
      return error.message;
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('socketexception') ||
        raw.contains('failed host lookup') ||
        raw.contains('clientexception')) {
      return 'Koneksi internet bermasalah. Pastikan perangkat terhubung ke jaringan.';
    }
    return 'Terjadi kendala saat memproses akun. Silakan coba beberapa saat lagi.';
  }
}
