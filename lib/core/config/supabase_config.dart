import 'package:supabase_flutter/supabase_flutter.dart';

import 'env_config.dart';

/// Inisialisasi tunggal Supabase client untuk seluruh lapisan Repository.
/// Screen dan Widget dilarang mengakses [client] secara langsung.
abstract final class SupabaseConfig {
  static bool _initialized = false;
  static String? _initError;

  static bool get isInitialized => _initialized;
  static String? get initError => _initError;

  static Future<bool> initialize() async {
    if (_initialized) return true;

    if (!EnvConfig.isConfigured) {
      _initError =
          'Kredensial Supabase belum dikonfigurasi. Salin env.example.json ke env.json '
          'lalu jalankan dengan --dart-define-from-file=env.json.';
      return false;
    }

    try {
      await Supabase.initialize(
        url: EnvConfig.supabaseUrl,
        publishableKey: EnvConfig.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      _initialized = true;
      _initError = null;
      return true;
    } catch (e) {
      _initError = 'Gagal menginisialisasi koneksi Supabase: $e';
      return false;
    }
  }

  /// Akses client Supabase khusus untuk `data/*_repository.dart`.
  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError(
        _initError ?? 'Supabase belum diinisialisasi. Panggil SupabaseConfig.initialize() dulu.',
      );
    }
    return Supabase.instance.client;
  }
}
