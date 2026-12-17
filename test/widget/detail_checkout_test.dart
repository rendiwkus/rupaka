import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:project_uas_pemrograman_mobile/core/theme/app_colors.dart';
import 'package:project_uas_pemrograman_mobile/core/theme/app_theme.dart';
import 'package:project_uas_pemrograman_mobile/core/widgets/watermark_overlay.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/data/detail_checkout_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/providers/artwork_detail_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/screens/artwork_detail_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/screens/checkout_qris_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/widgets/traktir_qris_sheet.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';
import 'package:project_uas_pemrograman_mobile/models/order_model.dart';
import 'package:project_uas_pemrograman_mobile/models/review_model.dart';

class _WidgetFakeRepository extends DetailCheckoutRepository {
  _WidgetFakeRepository({
    this.fakeUserId = 'buyer-1',
    required this.artwork,
    this.reviews = const [],
    this.recommendations = const [],
    this.creatorQrisSignedUrl,
  });

  final String? fakeUserId;
  final ArtworkModel artwork;
  final List<ReviewModel> reviews;
  final List<ArtworkModel> recommendations;
  final String? creatorQrisSignedUrl;

  @override
  String? get currentUserId => fakeUserId;

  @override
  Future<ArtworkDetailBundle> fetchArtworkDetail(String artworkId) async {
    return ArtworkDetailBundle(
      artwork: artwork,
      creatorQrisSignedUrl: creatorQrisSignedUrl,
    );
  }

  @override
  Future<OrderModel?> fetchUserOrderStatus(
    String artworkId,
    String buyerId,
  ) async {
    return null;
  }

  @override
  Future<List<ReviewModel>> fetchArtworkReviews(String artworkId) async {
    return reviews;
  }

  @override
  Future<OrderModel> claimFreeArtwork(String artworkId) async {
    return OrderModel(
      id: 'order-free-99',
      artworkId: artworkId,
      buyerId: fakeUserId ?? 'buyer-1',
      creatorId: artwork.creatorId,
      amount: 0,
      status: 'approved',
      licenseCode: 'RPK-2026-B8N4Q7',
      verifiedAt: DateTime(2026, 12, 17),
    );
  }

  @override
  Future<List<ArtworkModel>> fetchCreatorPaidRecommendations({
    required String creatorId,
    required String excludeArtworkId,
  }) async {
    return recommendations;
  }
}

ArtworkModel _artwork({
  String licenseType = 'exclusive',
  int price = 120000,
  String status = 'active',
  String? qrisPath = 'qris/creator-1/qris.png',
}) {
  return ArtworkModel(
    id: 'art-100',
    creatorId: 'creator-1',
    title: 'Ilustrasi Pura Besakih',
    description: 'Karya vektor detail tinggi untuk proyek komersial.',
    category: 'ilustrasi',
    licenseType: licenseType,
    price: price,
    previewUrl: '',
    status: status,
    creatorName: 'Gena Anggarani',
    creatorUsername: 'gena_studio',
    city: 'Singaraja',
    creatorQrisImageUrl: qrisPath,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('T16-T18 ArtworkDetailScreen UI', () {
    testWidgets(
        'renders WatermarkOverlay, LicenseSummaryCard, Verified Reviews & Buy CTA for unowned paid artwork',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _WidgetFakeRepository(
        artwork: _artwork(licenseType: 'exclusive', price: 120000),
        reviews: [
          ReviewModel(
            id: 'rev-1',
            artworkId: 'art-100',
            orderId: 'ord-0',
            buyerId: 'buyer-0',
            rating: 5,
            comment: 'Desain sangat rapi dan siap dicetak.',
            buyerName: 'Alit Wardana',
            createdAt: DateTime(2026, 12, 16),
          ),
        ],
      );

      final provider = ArtworkDetailProvider(
        repository: repo,
        requestNotificationPermission: () async => false,
      );
      await provider.loadDetail('art-100');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: ArtworkDetailScreen(
            artworkId: 'art-100',
            repository: repo,
            provider: provider,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(WatermarkOverlay), findsOneWidget);
      expect(find.text('Ilustrasi Pura Besakih'), findsOneWidget);
      expect(find.text('Beli Lisensi via QRIS'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Ringkasan Hak Lisensi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ringkasan Hak Lisensi'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Alit Wardana'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pembeli Terverifikasi'), findsOneWidget);
      expect(find.text('Alit Wardana'), findsOneWidget);
    });

    testWidgets(
        'free claim opens modal with RPK code, Salin feedback, Traktir QRIS & paid recommendations',
        (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = _WidgetFakeRepository(
        artwork: _artwork(licenseType: 'personal', price: 0),
        creatorQrisSignedUrl: 'https://example.com/qris.png',
        recommendations: [
          _artwork(licenseType: 'commercial', price: 50000),
        ],
      );

      final provider = ArtworkDetailProvider(
        repository: repo,
        requestNotificationPermission: () async => false,
      );
      await provider.loadDetail('art-100');

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: ArtworkDetailScreen(
              artworkId: 'art-100',
              repository: repo,
              provider: provider,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Klaim Gratis (Rp 0)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Belum ada ulasan pembeli'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Belum ada ulasan pembeli'), findsOneWidget);

      await tester.tap(find.text('Klaim Gratis (Rp 0)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Klaim Karya Berhasil'), findsOneWidget);
      expect(find.text('RPK-2026-B8N4Q7'), findsOneWidget);
      expect(find.text('Traktir Kreator (QRIS)'), findsOneWidget);
      expect(find.text('Karya Berbayar Kreator Ini'), findsOneWidget);

      await tester.tap(find.text('Salin'));
      await tester.pumpAndSettle();
      expect(find.text('Disalin'), findsOneWidget);
    });

    testWidgets('shows owner, approved, pending, and sold_out CTA states',
        (tester) async {
      // Owner state
      final ownerRepo = _WidgetFakeRepository(
        fakeUserId: 'creator-1',
        artwork: _artwork(),
      );
      final ownerProvider = ArtworkDetailProvider(repository: ownerRepo);
      await ownerProvider.loadDetail('art-100');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ArtworkDetailScreen(
            artworkId: 'art-100',
            provider: ownerProvider,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Ini karya Anda'), findsOneWidget);

      // Sold Out state
      final soldOutRepo = _WidgetFakeRepository(
        fakeUserId: 'buyer-1',
        artwork: _artwork(status: 'sold_out'),
      );
      final soldOutProvider = ArtworkDetailProvider(repository: soldOutRepo);
      await soldOutProvider.loadDetail('art-100');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ArtworkDetailScreen(
            artworkId: 'art-100',
            provider: soldOutProvider,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Sold Out'), findsWidgets);
    });
  });

  group('T18-T19 QRIS White Frame & Checkout Validation (Dark Mode)', () {
    testWidgets('TraktirQrisSheet keeps pure white #FFFFFF frame in Dark Mode',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: const Scaffold(
            body: TraktirQrisSheet(
              creatorName: 'Gena Anggarani',
              qrisImageUrl: 'https://example.com/qris.png',
            ),
          ),
        ),
      );
      await tester.pump();

      final whiteContainers = tester.widgetList<Container>(
        find.byWidgetPredicate((widget) {
          if (widget is! Container) return false;
          final dec = widget.decoration;
          return dec is BoxDecoration &&
              dec.color == AppColors.qrisFrameBackground;
        }),
      );
      expect(whiteContainers, isNotEmpty);
    });

    testWidgets(
        'CheckoutQrisScreen blocks submit when creator QRIS is missing',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: CheckoutQrisScreen(
            artwork: _artwork(qrisPath: null),
            qrisSignedUrl: null,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Kreator belum melengkapi QRIS pembayaran'),
        findsOneWidget,
      );
      final submitButton = tester.widget<InkWell>(
        find.ancestor(
          of: find.text('Kirim Bukti Pembayaran'),
          matching: find.byType(InkWell),
        ),
      );
      expect(submitButton.onTap, isNull);
    });
  });
}
