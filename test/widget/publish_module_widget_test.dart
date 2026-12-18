import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/services/location_service.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/rupaka_button.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/data/auth_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/data/draft_storage_service.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/data/publish_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/providers/my_artworks_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/providers/publish_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/screens/my_artworks_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/screens/publish_screen.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';

final Uint8List _valid1x1Png = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _StubAuthRepository extends AuthRepository {
  @override
  User? get currentUser => const User(
        id: 'user-tri',
        appMetadata: {},
        userMetadata: {'full_name': 'Ni Komang Tri Lindyasari'},
        aud: 'authenticated',
        email: 'tri@undiksha.ac.id',
        createdAt: '2026-12-17T00:00:00Z',
      );

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();
}

class _StubLocationService extends LocationService {
  Object? error;

  @override
  Future<Position> getCurrentPosition() async {
    if (error != null) throw error!;
    return Position(
      longitude: 115.0882,
      latitude: -8.1120,
      timestamp: DateTime.utc(2026, 12, 17, 10, 0),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

class _StubPublishRepository extends PublishRepository {
  _StubPublishRepository({
    this.hasQris = false,
    List<ArtworkModel>? initialArtworks,
  }) : artworks = initialArtworks ?? [];

  bool hasQris;
  List<ArtworkModel> artworks;
  Object? fetchError;
  ArtworkModel? lastPublished;
  String? lastPublishedCity;
  double? lastPublishedLat;
  double? lastPublishedLng;

  @override
  Future<bool> hasCreatorQris(String userId) async => hasQris;

  @override
  Future<ArtworkModel> publishArtwork({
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
    PublishProgressCallback? onProgress,
  }) async {
    lastPublishedCity = city;
    lastPublishedLat = latitude;
    lastPublishedLng = longitude;
    onProgress?.call(0.5, PublishRepository.stepUploadingAsset);
    onProgress?.call(1.0, PublishRepository.stepSavingCatalog);
    lastPublished = ArtworkModel(
      id: 'art-new-1',
      creatorId: creatorId,
      title: title,
      description: description,
      category: category.value,
      licenseType: licenseType.value,
      price: price,
      previewUrl: 'previews/art-new-1/${preview.fileName}',
      city: city,
      latitude: latitude,
      longitude: longitude,
    );
    return lastPublished!;
  }

  @override
  Future<List<ArtworkModel>> fetchMyArtworks(String creatorId) async {
    if (fetchError != null) throw fetchError!;
    return List<ArtworkModel>.from(artworks);
  }

  @override
  Future<ArtworkModel> updateArtworkMetadata(
    String id,
    String title,
    String description,
    int price,
  ) async {
    final target = artworks.firstWhere((item) => item.id == id);
    final updated = target.copyWith(
      title: title,
      description: description,
      price: price,
    );
    artworks = artworks.map((item) => item.id == id ? updated : item).toList();
    return updated;
  }

  @override
  Future<ArtworkModel> toggleArchiveStatus(
    String id,
    ArtworkStatus newStatus,
  ) async {
    final target = artworks.firstWhere((item) => item.id == id);
    final updated = target.copyWith(status: newStatus.value);
    artworks = artworks.map((item) => item.id == id ? updated : item).toList();
    return updated;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('PublishScreen widget tests (T12–T14)', () {
    testWidgets(
      'enforces Personal=0, shows QRIS banner, detects GPS, auto-saves draft, and publishes cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({});
        final authProvider = AuthProvider(repository: _StubAuthRepository());
        await authProvider.initialize();

        final repo = _StubPublishRepository(hasQris: false);
        final publishProvider = PublishProvider(repository: repo);
        final locationService = _StubLocationService();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.light,
              home: PublishScreen(
                publishProvider: publishProvider,
                locationService: locationService,
                previewPicker: (ImageSource _) async => PublishMediaFile(
                  bytes: _valid1x1Png,
                  fileName: 'cover.png',
                ),
                assetPicker: () async => PublishMediaFile(
                  bytes: Uint8List.fromList([1, 2, 3, 4, 5]),
                  fileName: 'paket_karya.zip',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Harga awal untuk Personal adalah 0 & disabled
        await tester.scrollUntilVisible(
          find.byKey(const Key('publish-price-field')),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        final priceField = tester.widget<TextFormField>(
          find.byKey(const Key('publish-price-field')),
        );
        expect(priceField.controller?.text, '0');
        expect(priceField.enabled, isFalse);

        // Pilih Eksklusif -> harga aktif & banner peringatan QRIS muncul
        await tester.scrollUntilVisible(
          find.text('Eksklusif (1x Jual)'),
          -180,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Eksklusif (1x Jual)'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('publish-price-field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          tester
              .widget<TextFormField>(find.byKey(const Key('publish-price-field')))
              .enabled,
          isTrue,
        );
        expect(find.byKey(const Key('qris-warning-banner')), findsOneWidget);

        // Kembalikan ke Personal -> harga kembali 0 & banner QRIS hilang
        await tester.scrollUntilVisible(
          find.text('Personal (Gratis)'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Personal (Gratis)'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('publish-price-field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('qris-warning-banner')), findsNothing);
        expect(
          tester
              .widget<TextFormField>(find.byKey(const Key('publish-price-field')))
              .controller
              ?.text,
          '0',
        );

        // Pilih Pratinjau & File Asli
        await tester.scrollUntilVisible(
          find.byKey(const Key('pick-preview-area')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.byKey(const Key('pick-preview-area')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih dari Galeri'));
        await tester.pumpAndSettle();
        expect(find.text('cover.png'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.byKey(const Key('pick-asset-area')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text(
            'Karya vektor (.AI, .EPS, .SVG, .CDR) atau paket preset wajib dikemas dalam .ZIP atau diekspor sebagai Vector .PDF (maks. 25 MB).',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('pick-asset-area')));
        await tester.pumpAndSettle();
        expect(find.text('paket_karya.zip'), findsOneWidget);

        // Isi Judul & Deskripsi
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Contoh: Ilustrasi Flora Nusantara — Paket Vektor',
          ),
          'Ilustrasi Flora Bali',
        );
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Jelaskan detail berkas, resolusi, dan cakupan karya (minimal 10 karakter)',
          ),
          'Paket ilustrasi flora resolusi tinggi untuk keperluan personal.',
        );

        // Isi Kota & Deteksi Lokasi GPS
        await tester.scrollUntilVisible(
          find.byKey(const Key('detect-gps-button')),
          260,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          find.byKey(const Key('publish-city-field')),
          'Singaraja',
        );
        await tester.tap(find.byKey(const Key('detect-gps-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('gps-coordinates-status')), findsOneWidget);

        // Tunggu auto-save debounce 500ms -> draf tersimpan
        await tester.pump(const Duration(milliseconds: 600));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(AppConstants.prefPublishDraftKey), isNotNull);

        // Uji gagal GPS tidak memblokir input kota manual
        locationService.error = const LocationException(
          'Izin lokasi ditolak.',
        );
        await tester.tap(find.byKey(const Key('detect-gps-button')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Anda tetap dapat mengetik nama kota secara manual'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Submit karya -> sukses & draf otomatis dihapus
        final submitFinder = find.widgetWithText(
          RupakaButton,
          'Publikasikan Karya',
        );
        await tester.scrollUntilVisible(
          submitFinder,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(submitFinder);
        await tester.pumpAndSettle();
        await tester.tap(submitFinder);
        await tester.pumpAndSettle();

        expect(repo.lastPublished?.title, 'Ilustrasi Flora Bali');
        expect(repo.lastPublishedCity, 'Singaraja');
        expect(repo.lastPublishedLat, -8.1120);
        expect(repo.lastPublishedLng, 115.0882);
        expect(prefs.getString(AppConstants.prefPublishDraftKey), isNull);

        publishProvider.dispose();
        authProvider.dispose();
      },
    );

    testWidgets(
      'displays DraftBanner on Dark Mode, restores draft, and discards draft',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          AppConstants.prefPublishDraftKey: jsonEncode({
            'title': 'Draf Preset Ubud',
            'description': 'Deskripsi draf tersimpan dari sesi sebelumnya.',
            'category': ArtworkCategory.preset.value,
            'licenseType': LicenseType.personal.value,
            'price': 0,
            'city': 'Gianyar',
            'latitude': -8.5069,
            'longitude': 115.2625,
            'savedAt': '2026-12-17T08:00:00.000Z',
          }),
        });

        final authProvider = AuthProvider(repository: _StubAuthRepository());
        await authProvider.initialize();
        final publishProvider = PublishProvider(
          repository: _StubPublishRepository(hasQris: true),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: PublishScreen(publishProvider: publishProvider),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('publish-draft-banner')), findsOneWidget);
        expect(find.textContaining('Draf Preset Ubud'), findsOneWidget);

        await tester.tap(find.byKey(const Key('restore-draft-button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('publish-draft-banner')), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Draf Preset Ubud'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Draf Preset Ubud'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const Key('gps-coordinates-status')),
          260,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Gianyar'), findsOneWidget);
        expect(find.byKey(const Key('gps-coordinates-status')), findsOneWidget);

        // Uji hapus draf pada banner
        const draftService = DraftStorageService();
        await draftService.saveDraft(
          PublishDraft(
            title: 'Draf Akan Dihapus',
            description: 'Deskripsi minimal sepuluh karakter',
            category: ArtworkCategory.ilustrasi.value,
            licenseType: LicenseType.personal.value,
            price: 0,
            savedAt: DateTime.utc(2026, 12, 17, 9, 0),
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: PublishScreen(
                key: const ValueKey('discard-draft-screen'),
                publishProvider: PublishProvider(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('publish-draft-banner')), findsOneWidget);
        await tester.tap(find.byKey(const Key('discard-draft-button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('publish-draft-banner')), findsNothing);
        expect(await draftService.loadDraft(), isNull);

        publishProvider.dispose();
        authProvider.dispose();
      },
    );
  });

  group('MyArtworksScreen widget tests (T15)', () {
    testWidgets('shows empty state with Unggah Karya Pertama and error state',
        (tester) async {
      final authProvider = AuthProvider(repository: _StubAuthRepository());
      await authProvider.initialize();

      final repo = _StubPublishRepository(initialArtworks: []);
      final myProvider = MyArtworksProvider(repository: repo);

      var ctaPressed = false;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.light,
            home: MyArtworksScreen(
              myArtworksProvider: myProvider,
              onUploadFirstPressed: () => ctaPressed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unggah Karya Pertama'), findsOneWidget);
      await tester.tap(find.text('Unggah Karya Pertama'));
      await tester.pump();
      expect(ctaPressed, isTrue);

      repo.fetchError = Exception('SocketException: Network is unreachable');
      await myProvider.loadMyArtworks('user-tri');
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsOneWidget);

      myProvider.dispose();
      authProvider.dispose();
    });

    testWidgets(
      'displays Active/Sold Out/Archived badges, locks Sold Out price & archive, and edits/archives Active',
      (tester) async {
        final authProvider = AuthProvider(repository: _StubAuthRepository());
        await authProvider.initialize();

        final repo = _StubPublishRepository(
          initialArtworks: const [
            ArtworkModel(
              id: 'art-1',
              creatorId: 'user-tri',
              title: 'Ilustrasi Tari Legong',
              description: 'Ilustrasi vektor resolusi tinggi siap cetak.',
              category: 'ilustrasi',
              licenseType: 'commercial',
              price: 85000,
              previewUrl: 'previews/art-1/cover.png',
              status: 'active',
              city: 'Singaraja',
            ),
            ArtworkModel(
              id: 'art-2',
              creatorId: 'user-tri',
              title: 'Karya Eksklusif Terjual',
              description: 'Karya eksklusif yang sudah laku terjual.',
              category: 'template',
              licenseType: 'exclusive',
              price: 300000,
              previewUrl: 'previews/art-2/cover.png',
              status: 'sold_out',
            ),
            ArtworkModel(
              id: 'art-3',
              creatorId: 'user-tri',
              title: 'E-Book Diarsipkan',
              description: 'Panduan tipografi kreatif untuk desainer muda.',
              category: 'ebook',
              licenseType: 'personal',
              price: 0,
              previewUrl: 'previews/art-3/cover.png',
              status: 'archived',
            ),
          ],
        );
        final myProvider = MyArtworksProvider(repository: repo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: MyArtworksScreen(myArtworksProvider: myProvider),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Active'), findsOneWidget);
        expect(find.text('Sold Out'), findsOneWidget);
        expect(find.text('Archived'), findsOneWidget);

        // Edit Sold Out -> field harga disabled
        await tester.tap(find.byKey(const Key('edit-artwork-art-2')));
        await tester.pumpAndSettle();
        final soldOutPriceField = tester.widget<TextFormField>(
          find.byKey(const Key('edit-artwork-price-field')),
        );
        expect(soldOutPriceField.enabled, isFalse);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Edit Active -> ubah judul & simpan
        await tester.tap(find.byKey(const Key('edit-artwork-art-1')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('edit-artwork-title-field')),
          'Ilustrasi Tari Legong V2',
        );
        await tester.tap(find.byKey(const Key('save-artwork-edit-button')));
        await tester.pumpAndSettle();
        expect(find.text('Ilustrasi Tari Legong V2'), findsOneWidget);

        // Arsipkan Active lewat showRupakaDialog
        await tester.tap(find.byKey(const Key('archive-artwork-art-1')));
        await tester.pumpAndSettle();
        expect(find.text('Arsipkan Karya?'), findsOneWidget);
        await tester.tap(find.text('Arsipkan').last);
        await tester.pumpAndSettle();
        expect(
          myProvider.artworks.firstWhere((a) => a.id == 'art-1').isArchived,
          isTrue,
        );

        myProvider.dispose();
        authProvider.dispose();
      },
    );
  });
}
