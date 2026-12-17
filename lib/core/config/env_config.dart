/// Konfigurasi kredensial lingkungan Rupaka dari `--dart-define-from-file=env.json`.
abstract final class EnvConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String oauthRedirectUrl = 'io.rupaka.app://login-callback/';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('your-project-id') &&
      !supabaseAnonKey.contains('your-supabase-anon-key');

  /// Memvalidasi apakah `env.json` telah disuntikkan saat run/build.
  static void validate() {
    if (!isConfigured) {
      throw StateError(
        'Konfigurasi Supabase belum tersedia. Jalankan aplikasi dengan '
        '`flutter run --dart-define-from-file=env.json` setelah mengisi env.json.',
      );
    }
  }
}
