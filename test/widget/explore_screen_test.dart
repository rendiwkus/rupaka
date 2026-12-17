import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_uas_pemrograman_mobile/core/router/app_router.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/license_badge.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/offline_banner.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_shimmer.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_state_views.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/screens/artwork_detail_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/data/explore_cache_service.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/data/explore_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/presentation/providers/explore_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/presentation/screens/explore_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/presentation/widgets/artwork_card.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';

class _StubExploreRepository extends ExploreRepository {
  _StubExploreRepository({
    this.artworks = const [],
    this.error,
    this.completer,
  });

  List<ArtworkModel> artworks;
  Object? error;
  Completer<List<ArtworkModel>>? completer;

  @override
  Future<List<ArtworkModel>> fetchArtworks() async {
    if (completer != null) return completer!.future;
    if (error != null) throw error!;
    return artworks;
  }
}

class _StubExploreCacheService extends ExploreCacheService {
  _StubExploreCacheService({this.cached = const []});

  List<ArtworkModel> cached;

  @override
  Future<bool> saveArtworks(
    List<ArtworkModel> artworks, {
    DateTime? updatedAt,
  }) async {
    cached = artworks.take(ExploreCacheService.maxItems).toList();
    return true;
  }

  @override
  Future<List<ArtworkModel>> loadCachedArtworks() async => cached;
}

Widget _wrapApp(Widget home, {ThemeMode themeMode = ThemeMode.light}) {
  return MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: MaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: home,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ExploreScreen & ArtworkCard (T07)', () {
    testWidgets('shows ExploreGridSkeleton while loading', (tester) async {
      final completer = Completer<List<ArtworkModel>>();
      final provider = ExploreProvider(
        repository: _StubExploreRepository(completer: completer),
      );

      await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
      await tester.pump();

      expect(find.byType(ExploreGridSkeleton), findsOneWidget);

      completer.complete(const []);
      await tester.pumpAndSettle();
      provider.dispose();
    });

    testWidgets('shows RupakaEmptyState when catalogue is empty',
        (tester) async {
      final provider = ExploreProvider(
        repository: _StubExploreRepository(artworks: const []),
      );

      await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
      await tester.pumpAndSettle();

      expect(find.byType(RupakaEmptyState), findsOneWidget);
      expect(find.text('Belum Ada Karya'), findsOneWidget);
      provider.dispose();
    });

    testWidgets('shows RupakaErrorView with Coba Lagi button and retries',
        (tester) async {
      final repo = _StubExploreRepository(
        error: Exception('SocketException: offline'),
      );
      final provider = ExploreProvider(repository: repo);

      await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
      await tester.pumpAndSettle();

      expect(find.byType(RupakaErrorView), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);

      repo.error = null;
      repo.artworks = const [
        ArtworkModel(
          id: 'art-1',
          creatorId: 'creator-1',
          title: 'Ilustrasi Barong',
          description: 'Karya vektor Bali',
          category: 'ilustrasi',
          licenseType: 'personal',
          price: 0,
          previewUrl: '',
          creatorName: 'Brilianta',
          creatorCity: 'Singaraja',
        ),
      ];

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.byType(ArtworkCard), findsOneWidget);
      provider.dispose();
    });

    testWidgets(
      'renders free & sold out exclusive cards in Dark Mode and navigates to detail',
      (tester) async {
        final provider = ExploreProvider(
          repository: _StubExploreRepository(
            artworks: const [
              ArtworkModel(
                id: 'art-free',
                creatorId: 'creator-1',
                title: 'Preset Pagi Singaraja',
                description: 'Preset warna hangat',
                category: 'preset',
                licenseType: 'personal',
                price: 0,
                previewUrl: '',
                creatorName: 'Brilianta',
                creatorCity: 'Singaraja',
              ),
              ArtworkModel(
                id: 'art-sold',
                creatorId: 'creator-2',
                title: 'Poster Eksklusif',
                description: 'Karya eksklusif 1x jual',
                category: 'ilustrasi',
                licenseType: 'exclusive',
                price: 150000,
                previewUrl: '',
                status: 'sold_out',
                creatorName: 'Rendi',
                city: 'Denpasar',
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          _wrapApp(
            ExploreScreen(provider: provider),
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ArtworkCard), findsNWidgets(2));
        expect(find.byType(LicenseBadge), findsNWidgets(2));
        expect(
          find.descendant(
            of: find.byType(ArtworkCard),
            matching: find.text('Gratis'),
          ),
          findsOneWidget,
        );
        expect(find.text('Rp 150.000'), findsOneWidget);
        expect(find.text('SOLD OUT'), findsOneWidget);
        expect(find.text('Brilianta · Singaraja'), findsOneWidget);
        expect(find.text('Rendi · Denpasar'), findsOneWidget);

        await tester.tap(find.text('Preset Pagi Singaraja'));
        await tester.pumpAndSettle();

        expect(find.text('Detail Karya'), findsWidgets);
        final detailFinder = find.byType(ArtworkDetailScreen);
        expect(detailFinder, findsOneWidget);
        expect(
          tester.widget<ArtworkDetailScreen>(detailFinder).artworkId,
          'art-free',
        );
        provider.dispose();
      },
    );

    testWidgets(
      'filters by search/category/price and resets filters from empty state (T08)',
      (tester) async {
        final provider = ExploreProvider(
          repository: _StubExploreRepository(
            artworks: const [
              ArtworkModel(
                id: 'art-1',
                creatorId: 'creator-1',
                title: 'Preset Pagi Singaraja',
                description: 'Preset warna hangat',
                category: 'preset',
                licenseType: 'personal',
                price: 0,
                previewUrl: '',
                creatorName: 'Brilianta',
              ),
              ArtworkModel(
                id: 'art-2',
                creatorId: 'creator-2',
                title: 'Poster Eksklusif',
                description: 'Ilustrasi edisi terbatas',
                category: 'ilustrasi',
                licenseType: 'exclusive',
                price: 150000,
                previewUrl: '',
                creatorName: 'Rendi',
              ),
            ],
          ),
        );

        await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
        await tester.pumpAndSettle();
        expect(find.byType(ArtworkCard), findsNWidgets(2));

        // Ketik query yang tidak cocok -> tunggu debounce 350ms -> tampil Reset Filter
        await tester.enterText(find.byType(TextField), 'tidak-ada-karya');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        expect(find.text('Karya Tidak Ditemukan'), findsOneWidget);
        expect(find.text('Reset Filter'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.byType(ArtworkCard), findsNWidgets(2));
        expect(provider.hasActiveFilters, isFalse);
        provider.dispose();
      },
    );

    testWidgets(
      'shows OfflineBanner with cached artworks and supports filtering offline (T10)',
      (tester) async {
        final provider = ExploreProvider(
          repository: _StubExploreRepository(
            error: Exception('SocketException: Failed host lookup'),
          ),
          cacheService: _StubExploreCacheService(
            cached: const [
              ArtworkModel(
                id: 'cache-1',
                creatorId: 'creator-1',
                title: 'Ilustrasi Barong Offline',
                description: 'Karya tersimpan di cache',
                category: 'ilustrasi',
                licenseType: 'personal',
                price: 0,
                previewUrl: '',
                creatorName: 'Brilianta',
              ),
              ArtworkModel(
                id: 'cache-2',
                creatorId: 'creator-2',
                title: 'Foto Lovina Eksklusif',
                description: 'Foto pagi di Bali Utara',
                category: 'fotografi',
                licenseType: 'exclusive',
                price: 180000,
                previewUrl: '',
                creatorName: 'Rendi',
              ),
            ],
          ),
        );

        await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
        await tester.pumpAndSettle();

        expect(find.byType(OfflineBanner), findsOneWidget);
        expect(
          find.text('Mode Offline — menampilkan data tersimpan'),
          findsOneWidget,
        );
        expect(find.byType(ArtworkCard), findsNWidgets(2));

        // Filter kategori tetap bekerja pada data cache offline
        await tester.tap(find.text('Fotografi'));
        await tester.pumpAndSettle();

        expect(find.byType(ArtworkCard), findsOneWidget);
        expect(find.text('Foto Lovina Eksklusif'), findsOneWidget);
        expect(
          find.text('Mode Offline — menampilkan data tersimpan'),
          findsOneWidget,
        );
        provider.dispose();
      },
    );

    testWidgets(
      'shows RupakaErrorView without OfflineBanner message when offline and cache is empty (T10)',
      (tester) async {
        final provider = ExploreProvider(
          repository: _StubExploreRepository(
            error: Exception('SocketException: Failed host lookup'),
          ),
          cacheService: _StubExploreCacheService(cached: const []),
        );

        await tester.pumpWidget(_wrapApp(ExploreScreen(provider: provider)));
        await tester.pumpAndSettle();

        expect(find.byType(RupakaErrorView), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.byType(OfflineBanner), findsNothing);
        expect(
          find.text('Mode Offline — menampilkan data tersimpan'),
          findsNothing,
        );
        provider.dispose();
      },
    );
  });
}

