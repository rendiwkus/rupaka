import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/auth_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/welcome_showcase_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/welcome_showcase_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/screens/welcome_screen.dart';

class _FakeWelcomeShowcaseRepository extends WelcomeShowcaseRepository {
  _FakeWelcomeShowcaseRepository({
    this.remoteItems = const [],
    this.shouldFailFetch = false,
  });

  final List<WelcomeShowcaseItem> remoteItems;
  final bool shouldFailFetch;

  @override
  Future<List<WelcomeShowcaseItem>> fetchLatestShowcase({
    int limit = WelcomeShowcaseRepository.maxShowcaseItems,
  }) async {
    if (shouldFailFetch) {
      throw StateError('Network offline');
    }
    return remoteItems.take(limit).toList(growable: false);
  }
}

class _StreamAuthRepository extends AuthRepository {
  _StreamAuthRepository(this._controller);

  final StreamController<AuthState> _controller;

  @override
  User? get currentUser => null;

  @override
  Stream<AuthState> get authStateChanges => _controller.stream;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('U02 WelcomeShowcaseProvider & Dynamic WelcomeScreen', () {
    test('merges live artworks with curated fallbacks and persists cache',
        () async {
      SharedPreferences.setMockInitialValues({});
      const liveItem = WelcomeShowcaseItem(
        id: 'art-live-1',
        title: 'Wayang Kamasan Modern',
        category: 'ilustrasi',
        license: LicenseType.commercial,
        price: 120000,
        creatorName: 'Rendi Studio',
        fallbackPattern: ShowcaseFallbackPattern.arch,
        assetFallbackPath: 'assets/images/showcase/showcase_ilustrasi.jpg',
        isRemote: true,
      );

      final repo = _FakeWelcomeShowcaseRepository(remoteItems: [liveItem]);
      final provider = WelcomeShowcaseProvider(repository: repo);

      await provider.loadShowcase();

      expect(provider.hasLiveArtworks, isTrue);
      expect(provider.items.length, 8);
      expect(provider.topRowItems.length, 4);
      expect(provider.bottomRowItems.length, 4);
      expect(provider.topRowItems.first.title, 'Wayang Kamasan Modern');
      expect(provider.topRowItems.first.creatorName, 'Rendi Studio');

      // Pastikan cache tersimpan dan dapat dibaca kembali saat offline
      final offlineRepo = _FakeWelcomeShowcaseRepository(shouldFailFetch: true);
      final cached = await offlineRepo.loadCachedShowcase();
      expect(cached.length, 1);
      expect(cached.first.title, 'Wayang Kamasan Modern');

      provider.dispose();
    });

    test('stays resilient with 8 curated items when offline without cache',
        () async {
      SharedPreferences.setMockInitialValues({});
      final provider = WelcomeShowcaseProvider(
        repository: _FakeWelcomeShowcaseRepository(shouldFailFetch: true),
      );

      await provider.loadShowcase();

      expect(provider.hasLiveArtworks, isFalse);
      expect(provider.items.length, 8);
      expect(provider.topRowItems.length, 4);
      expect(provider.bottomRowItems.length, 4);

      provider.dispose();
    });

    testWidgets('WelcomeScreen renders live showcase artwork title & price',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final provider = WelcomeShowcaseProvider(
        repository: _FakeWelcomeShowcaseRepository(
          remoteItems: const [
            WelcomeShowcaseItem(
              id: 'art-live-2',
              title: 'Karya Terbaru U02',
              category: 'fotografi',
              license: LicenseType.exclusive,
              price: 350000,
              creatorName: 'Kadek Lens',
              fallbackPattern: ShowcaseFallbackPattern.horizon,
              assetFallbackPath:
                  'assets/images/showcase/showcase_fotografi.jpg',
              isRemote: true,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.light,
            home: WelcomeScreen(
              skipSplash: true,
              showcaseProvider: provider,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Karya Terbaru U02'), findsWidgets);
      expect(find.text('Kadek Lens · Fotografi'), findsWidgets);
      expect(find.text('Rp 350.000'), findsWidgets);

      provider.dispose();
    });
  });

  group('U03 Logout Private Local Cache Cleanup', () {
    test('signOut clears publish draft & offline certificates but keeps theme',
        () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefPublishDraftKey: '{"title":"Rahasia"}',
        AppConstants.prefOfflineCertsKey: '{"certs":["RPK-2026-ABC123"]}',
        AppConstants.prefThemeModeKey: 'dark',
        AppConstants.prefWelcomeSeenKey: true,
        AppConstants.prefWelcomeShowcaseCacheKey: '{"items":[]}',
      });

      const repo = AuthRepository();
      await repo.signOut();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.prefPublishDraftKey), isNull);
      expect(prefs.getString(AppConstants.prefOfflineCertsKey), isNull);
      expect(prefs.getString(AppConstants.prefThemeModeKey), 'dark');
      expect(prefs.getBool(AppConstants.prefWelcomeSeenKey), isTrue);
      expect(
        prefs.getString(AppConstants.prefWelcomeShowcaseCacheKey),
        isNotNull,
      );
    });

    test('AuthProvider clears private cache on AuthChangeEvent.signedOut',
        () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefPublishDraftKey: '{"title":"Draft Akun A"}',
        AppConstants.prefOfflineCertsKey: '{"certs":["RPK-2026-XYZ999"]}',
      });

      final controller = StreamController<AuthState>.broadcast();
      final provider = AuthProvider(
        repository: _StreamAuthRepository(controller),
      );

      controller.add(const AuthState(AuthChangeEvent.signedOut, null));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(AppConstants.prefPublishDraftKey), isNull);
      expect(prefs.getString(AppConstants.prefOfflineCertsKey), isNull);

      provider.dispose();
      await controller.close();
    });
  });
}
