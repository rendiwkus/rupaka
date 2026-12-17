import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/router/app_router.dart';
import 'package:project_uas_pemrograman_mobile/core/router/main_shell_screen.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/theme_provider.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/license_badge.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/offline_banner.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_button.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_overlays.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_shimmer.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_state_views.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/watermark_overlay.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/auth_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/profile_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/profile_provider.dart';
import 'package:project_uas_pemrograman_mobile/models/profile_model.dart';

class _SignedInAuthRepository extends AuthRepository {
  _SignedInAuthRepository({required this.signedIn});

  final bool signedIn;

  @override
  User? get currentUser => signedIn
      ? const User(
          id: 'user-1',
          appMetadata: {},
          userMetadata: {'full_name': 'Rendi Wija Kusuma'},
          aud: 'authenticated',
          email: 'rendi@undiksha.ac.id',
          createdAt: '2026-12-17T00:00:00Z',
        )
      : null;

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();
}

class _StubProfileRepository extends ProfileRepository {
  @override
  Future<ProfileModel?> fetchProfile(String userId) async {
    return ProfileModel(
      id: userId,
      fullName: 'Rendi Wija Kusuma',
      username: 'rendi_kus',
      city: 'Singaraja',
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('T03 Shared UI & Motion Kit', () {
    testWidgets('renders badges, watermark, offline banner, state views & skeletons',
        (tester) async {
      var retried = false;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    const OfflineBanner(isOffline: true),
                    const LicenseBadge(licenseType: LicenseType.personal),
                    LicenseBadge.fromCode('exclusive', compact: false),
                    const SizedBox(
                      height: 80,
                      width: 160,
                      child: WatermarkOverlay(
                        child: SizedBox.expand(),
                      ),
                    ),
                    const ExploreGridSkeleton(itemCount: 2),
                    const OrderListSkeleton(itemCount: 1),
                    const RupakaEmptyState(
                      title: 'Belum ada karya',
                      description: 'Coba ubah filter pencarian Anda.',
                    ),
                    RupakaErrorView(
                      message: 'Koneksi terputus.',
                      onRetry: () => retried = true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Mode Offline — menampilkan data tersimpan'),
        findsOneWidget,
      );
      expect(find.text('Personal'), findsOneWidget);
      expect(find.text('Eksklusif (1x Jual)'), findsOneWidget);
      expect(find.text('Belum ada karya'), findsOneWidget);

      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump();
      expect(retried, isTrue);
    });

    testWidgets('RupakaButton shows inline loading & overlays work cleanly',
        (tester) async {
      var tapped = false;
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  RupakaButton(
                    label: 'Buka Sheet',
                    onPressed: () {
                      tapped = true;
                      showRupakaSheet<void>(
                        context: context,
                        title: 'Pilih Sumber',
                        builder: (_) => const Text('Isi Bottom Sheet'),
                      );
                    },
                  ),
                  RupakaButton(
                    label: 'Buka Dialog',
                    onPressed: () async {
                      dialogResult = await showRupakaDialog(
                        context: context,
                        title: 'Konfirmasi Hapus',
                        message: 'Aksi ini tidak dapat dibatalkan.',
                        confirmLabel: 'Hapus',
                        isDestructive: true,
                      );
                    },
                  ),
                  RupakaButton(
                    label: 'Tampilkan Toast',
                    onPressed: () => showRupakaSnackBar(
                      context,
                      message: 'Kode lisensi disalin',
                      type: RupakaSnackBarType.success,
                    ),
                  ),
                  const RupakaButton(
                    label: 'Memproses',
                    isLoading: true,
                    onPressed: null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Inline loading spinner tampil
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Modal Bottom Sheet (pakai pump durasi eksplisit karena ada spinner loading di background)
      await tester.tap(find.text('Buka Sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(tapped, isTrue);
      expect(find.text('Pilih Sumber'), findsOneWidget);
      expect(find.text('Isi Bottom Sheet'), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Confirmation Dialog
      await tester.tap(find.text('Buka Dialog'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Konfirmasi Hapus'), findsOneWidget);
      await tester.tap(find.text('Hapus'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(dialogResult, isTrue);

      // Floating SnackBar
      await tester.tap(find.text('Tampilkan Toast'));
      await tester.pump();
      expect(find.text('Kode lisensi disalin'), findsOneWidget);
    });
  });

  group('T03 AppRootGate & MainShellScreen 4 Tabs', () {
    testWidgets('authenticated user lands on MainShellScreen and switches 4 tabs',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefWelcomeSeenKey: true,
      });
      final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
      final authProvider = AuthProvider(
        repository: _SignedInAuthRepository(signedIn: true),
      );
      final profileProvider = ProfileProvider(
        repository: _StubProfileRepository(),
      );
      await authProvider.initialize();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeProvider.themeMode,
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: const AppRootGate(skipWelcomeSplash: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainShellScreen), findsOneWidget);
      expect(find.text('Explore'), findsWidgets);
      expect(find.text('Publish'), findsWidgets);
      expect(find.text('Aktivitas'), findsWidgets);
      expect(find.text('Profil'), findsWidgets);

      // Pindah ke tab Profil dan uji toggle tema
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Rendi Wija Kusuma'), findsWidgets);

      await tester.tap(find.text('Mode Gelap'));
      await tester.pump();
      expect(themeProvider.themeMode, ThemeMode.dark);

      profileProvider.dispose();
      authProvider.dispose();
    });

    testWidgets('OAuth deep link callback route does not show 404 screen',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefWelcomeSeenKey: true,
      });
      final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
      final authProvider = AuthProvider(
        repository: _SignedInAuthRepository(signedIn: true),
      );
      final profileProvider = ProfileProvider(
        repository: _StubProfileRepository(),
      );
      await authProvider.initialize();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            initialRoute: '/?code=pkce-google-callback-123',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Halaman Tidak Ditemukan'), findsNothing);
      expect(find.byType(MainShellScreen), findsOneWidget);

      profileProvider.dispose();
      authProvider.dispose();
    });
  });
}
