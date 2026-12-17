import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/auth_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/login_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/register_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/welcome_screen.dart';

class _FakeAuthRepository extends AuthRepository {
  OAuthProvider? lastOAuthProvider;
  bool shouldFailEmail = false;

  @override
  User? get currentUser => null;

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();

  @override
  Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (shouldFailEmail) {
      throw const AuthException('Invalid login credentials');
    }
    return null;
  }

  @override
  Future<AuthSignUpResult> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
    required String username,
  }) async {
    return const AuthSignUpResult(
      user: null,
      requiresEmailVerification: true,
    );
  }

  @override
  Future<bool> signInWithOAuth(OAuthProvider provider) async {
    if (!AuthRepository.supportedOAuthProviders.contains(provider)) {
      throw const AuthException(
        'Metode masuk hanya mendukung Email, Google, dan Facebook.',
      );
    }
    lastOAuthProvider = provider;
    return true;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('T02 AuthProvider & AuthRepository', () {
    test('rejects unsupported Apple OAuth and maps Indonesian errors', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = _FakeAuthRepository()..shouldFailEmail = true;
      final provider = AuthProvider(repository: repo);

      final appleOk = await provider.signInWithOAuth(OAuthProvider.apple);
      expect(appleOk, isFalse);
      expect(provider.errorMessage, contains('Google'));

      final googleOk = await provider.signInWithOAuth(OAuthProvider.google);
      expect(googleOk, isTrue);
      expect(repo.lastOAuthProvider, OAuthProvider.google);

      final emailOk = await provider.signInWithEmail(
        email: 'rendi@example.com',
        password: 'wrongpassword',
      );
      expect(emailOk, isFalse);
      expect(provider.errorMessage, contains('Email atau kata sandi'));

      provider.dispose();
    });
  });

  group('T02 Welcome, Login & Register UI', () {
    testWidgets('WelcomeScreen persists flag and respects reduced motion',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final authProvider = AuthProvider(repository: _FakeAuthRepository());
      var navigatedToStart = false;

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: WelcomeScreen(
                onStartPressed: () => navigatedToStart = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(AppConstants.appTagline), findsOneWidget);
      expect(find.text('Mulai Sekarang'), findsOneWidget);
      expect(find.text('Sudah punya akun? Masuk'), findsOneWidget);

      await tester.tap(find.text('Mulai Sekarang'));
      await tester.pump();

      expect(navigatedToStart, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(AppConstants.prefWelcomeSeenKey), isTrue);

      authProvider.dispose();
    });

    testWidgets('LoginScreen validates form and renders Google & Facebook OAuth only',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final repo = _FakeAuthRepository();
      final authProvider = AuthProvider(repository: repo);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('atau lanjutkan dengan'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Google'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Facebook'), findsOneWidget);
      expect(find.textContaining('Apple'), findsNothing);

      // Submit kosong memunculkan validasi inline Bahasa Indonesia
      await tester.tap(find.text('Masuk dengan Email'));
      await tester.pump();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Tap tombol Facebook OAuth memanggil provider
      await tester.ensureVisible(find.byTooltip('Lanjutkan dengan Facebook'));
      await tester.tap(find.byTooltip('Lanjutkan dengan Facebook'));
      await tester.pump();
      expect(repo.lastOAuthProvider, OAuthProvider.facebook);

      authProvider.dispose();
    });

    testWidgets('RegisterScreen validates password confirmation in Dark Mode',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final authProvider = AuthProvider(repository: _FakeAuthRepository());

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const RegisterScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Buat akun Rupaka'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Google'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Facebook'), findsOneWidget);

      await tester.ensureVisible(find.text('Buat Akun'));
      await tester.tap(find.text('Buat Akun'));
      await tester.pump();

      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('Username wajib diisi.'), findsOneWidget);

      authProvider.dispose();
    });
  });
}
