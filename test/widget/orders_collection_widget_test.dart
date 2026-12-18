import 'dart:convert';

import 'package:flutter/services.dart';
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
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/collection_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/orders_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/review_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/collection_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/incoming_orders_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/review_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/screens/activity_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/screens/collection_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/screens/incoming_orders_screen.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/screens/license_certificate_screen.dart';
import 'package:project_uas_pemrograman_mobile/models/order_model.dart';
import 'package:project_uas_pemrograman_mobile/models/review_model.dart';

class _StubAuthRepository extends AuthRepository {
  @override
  User? get currentUser => const User(
        id: 'user-alit',
        appMetadata: {},
        userMetadata: {'full_name': 'Alit Junaedi'},
        aud: 'authenticated',
        email: 'alit@undiksha.ac.id',
        createdAt: '2026-12-17T00:00:00Z',
      );

  @override
  Stream<AuthState> get authStateChanges => const Stream<AuthState>.empty();
}

class _StubOrdersRepository extends OrdersRepository {
  _StubOrdersRepository(this.orders);

  List<OrderModel> orders;
  String? approvedId;
  String? rejectedId;
  String? rejectedReason;

  @override
  Future<List<OrderModel>> fetchIncomingOrders(String creatorId) async {
    return List<OrderModel>.from(orders);
  }

  @override
  Future<OrderModel> approveOrder(String orderId) async {
    approvedId = orderId;
    orders = orders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'approved',
          licenseCode: 'RPK-2026-EXCL77',
          artworkStatus: 'sold_out',
        );
      }
      return o;
    }).toList();
    return orders.firstWhere((o) => o.id == orderId);
  }

  @override
  Future<OrderModel> rejectOrder(String orderId, String reason) async {
    rejectedId = orderId;
    rejectedReason = reason;
    orders = orders.map((o) {
      if (o.id == orderId) {
        return o.copyWith(status: 'rejected', rejectionReason: reason);
      }
      return o;
    }).toList();
    return orders.firstWhere((o) => o.id == orderId);
  }
}

class _StubCollectionRepository extends CollectionRepository {
  _StubCollectionRepository({
    this.orders = const [],
    this.error,
    this.verifyResult,
  });

  final List<OrderModel> orders;
  final Object? error;
  LicenseVerificationResult? verifyResult;
  int verifyCalls = 0;

  @override
  Future<List<OrderModel>> fetchMyCollection(String buyerId) async {
    if (error != null) throw error!;
    return orders;
  }

  @override
  Future<String> getSecureDownloadUrl(String artworkId) async {
    return 'https://example.supabase.co/storage/v1/object/sign/rupaka-media/assets/$artworkId/master.zip?token=xyz';
  }

  @override
  Future<LicenseVerificationResult> verifyLicenseCode(
    String licenseCode,
  ) async {
    verifyCalls++;
    return verifyResult ??
        LicenseVerificationResult(isValid: false, licenseCode: licenseCode);
  }
}

class _StubReviewRepository extends ReviewRepository {
  int? lastRating;

  @override
  Future<Set<String>> fetchReviewedOrderIds(String buyerId) async => {};

  @override
  Future<ReviewModel> submitReview({
    required String artworkId,
    required String orderId,
    required String buyerId,
    required int rating,
    required String comment,
  }) async {
    lastRating = rating;
    return ReviewModel(
      id: 'rev-1',
      artworkId: artworkId,
      orderId: orderId,
      buyerId: buyerId,
      rating: rating,
      comment: comment,
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('IncomingOrdersScreen (T21–T22)', () {
    testWidgets(
        'shows exclusive confirmation dialog and validates rejection reason',
        (tester) async {
      final repo = _StubOrdersRepository([
        OrderModel(
          id: 'ord-exc',
          artworkId: 'art-exc',
          buyerId: 'buyer-1',
          creatorId: 'creator-1',
          amount: 250000,
          status: 'pending',
          artworkTitle: 'Ilustrasi Rangda Eksklusif',
          artworkLicenseType: 'exclusive',
          buyerName: 'Gena Anggarani',
          buyerUsername: 'gena_a',
          createdAt: DateTime.utc(2026, 12, 17, 7, 0),
        ),
        OrderModel(
          id: 'ord-com',
          artworkId: 'art-com',
          buyerId: 'buyer-2',
          creatorId: 'creator-1',
          amount: 75000,
          status: 'pending',
          artworkTitle: 'Template Slide Presentasi',
          artworkLicenseType: 'commercial',
          buyerName: 'Tri Lindyasari',
          createdAt: DateTime.utc(2026, 12, 17, 6, 0),
        ),
      ]);
      final provider = IncomingOrdersProvider(repository: repo);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ChangeNotifierProvider<IncomingOrdersProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const IncomingOrdersScreen(
                creatorId: 'creator-1',
                showAppBar: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ilustrasi Rangda Eksklusif'), findsOneWidget);
      expect(find.text('Rp 250.000'), findsOneWidget);

      final tolakButtons = find.text('Tolak');
      await tester.ensureVisible(tolakButtons.at(1));
      await tester.tap(tolakButtons.at(1));
      await tester.pumpAndSettle();

      expect(find.text('Tolak Pesanan?'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'abc');
      await tester.tap(find.text('Tolak').last);
      await tester.pump();
      expect(find.text('Minimal 5 karakter.'), findsOneWidget);
      expect(repo.rejectedId, isNull);

      await tester.enterText(find.byType(TextFormField), 'Bukti transfer buram');
      await tester.tap(find.text('Tolak').last);
      await tester.pumpAndSettle();
      expect(repo.rejectedId, 'ord-com');
      expect(repo.rejectedReason, 'Bukti transfer buram');

      await tester.ensureVisible(find.text('Setujui').first);
      await tester.tap(find.text('Setujui').first);
      await tester.pumpAndSettle();
      expect(find.text('Setujui Pesanan Eksklusif?'), findsOneWidget);
      expect(find.textContaining('Sold Out'), findsOneWidget);

      await tester.tap(find.text('Ya, Setujui'));
      await tester.pumpAndSettle();
      expect(repo.approvedId, 'ord-exc');
      expect(find.textContaining('RPK-2026-EXCL77'), findsWidgets);

      provider.dispose();
    });
  });

  group('CollectionScreen, Certificate & VerifiedReview (T23–T25)', () {
    testWidgets(
        'downloads original file and submits verified review on narrow screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      Uri? launchedUri;

      final collectionRepo = _StubCollectionRepository(
        orders: [
          OrderModel(
            id: 'ord-approved',
            artworkId: 'art-1',
            buyerId: 'buyer-1',
            creatorId: 'creator-1',
            amount: 50000,
            status: 'approved',
            licenseCode: 'RPK-2026-K9M2P4',
            artworkTitle: 'Preset Film Analog Bali',
            artworkLicenseType: 'commercial',
            creatorName: 'Rendi Wija Kusuma',
            buyerName: 'Alit Junaedi',
            verifiedAt: DateTime.utc(2026, 12, 17, 9, 0),
          ),
        ],
      );
      final reviewRepo = _StubReviewRepository();
      final collectionProvider = CollectionProvider(repository: collectionRepo);
      final reviewProvider = ReviewProvider(repository: reviewRepo);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider<CollectionProvider>.value(
                value: collectionProvider,
              ),
              ChangeNotifierProvider<ReviewProvider>.value(
                value: reviewProvider,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: CollectionScreen(
                buyerId: 'buyer-1',
                showAppBar: true,
                onLaunchDownloadUrl: (uri) async {
                  launchedUri = uri;
                  return true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Preset Film Analog Bali'), findsOneWidget);
      expect(find.text('RPK-2026-K9M2P4'), findsOneWidget);

      await tester.tap(find.text('Unduh File Asli'));
      await tester.pumpAndSettle();
      expect(launchedUri?.toString(), contains('master.zip'));

      await tester.tap(find.text('Beri Ulasan'));
      await tester.pumpAndSettle();
      expect(find.text('Beri Ulasan Terverifikasi'), findsOneWidget);

      await tester.tap(find.text('Kirim Ulasan'));
      await tester.pump();
      expect(
        find.text('Rating wajib dipilih antara 1 sampai 5 bintang.'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('5 bintang'));
      await tester.enterText(
        find.byType(TextFormField),
        'Warna preset sangat natural dan mudah dipakai.',
      );
      await tester.tap(find.text('Kirim Ulasan'));
      await tester.pumpAndSettle();

      expect(reviewRepo.lastRating, 5);
      expect(find.text('Sudah Diulas'), findsOneWidget);

      collectionProvider.dispose();
      reviewProvider.dispose();
    });

    testWidgets('shows OfflineBanner when offline and still opens certificate',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefOfflineCertsKey: jsonEncode([
          {
            'orderId': 'ord-cached',
            'licenseCode': 'RPK-2026-CCH123',
            'artworkTitle': 'Ilustrasi Offline',
            'creatorName': 'Rendi',
            'buyerName': 'Alit',
            'licenseType': 'personal',
            'verifiedAt': '2026-12-17T08:00:00.000Z',
            'previewSignedUrl': null,
            'buyerId': 'buyer-1',
          },
        ]),
      });

      final collectionProvider = CollectionProvider(
        repository: _StubCollectionRepository(
          error: Exception('SocketException: Network is unreachable'),
        ),
      );
      final reviewProvider = ReviewProvider(repository: _StubReviewRepository());

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider<CollectionProvider>.value(
                value: collectionProvider,
              ),
              ChangeNotifierProvider<ReviewProvider>.value(
                value: reviewProvider,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const CollectionScreen(buyerId: 'buyer-1', showAppBar: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Mode Offline — menampilkan data tersimpan'),
        findsOneWidget,
      );
      expect(find.text('Ilustrasi Offline'), findsOneWidget);
      expect(find.text('Beri Ulasan'), findsNothing);

      await tester.tap(find.text('Lihat Sertifikat'));
      await tester.pumpAndSettle();
      expect(find.text('TERVERIFIKASI'), findsOneWidget);
      expect(find.text('RPK-2026-CCH123'), findsOneWidget);

      collectionProvider.dispose();
      reviewProvider.dispose();
    });

    testWidgets(
        'opens offline certificate by orderId in dark mode and copies code',
        (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>;
          copiedText = args['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      SharedPreferences.setMockInitialValues({
        AppConstants.prefOfflineCertsKey: jsonEncode([
          {
            'orderId': 'ord-off',
            'licenseCode': 'RPK-2026-OFF999',
            'artworkTitle': 'Panduan Desain Editorial',
            'creatorName': 'Rendi Wija Kusuma',
            'buyerName': 'I Ketut Alit Junaedi Wardana',
            'licenseType': 'personal',
            'verifiedAt': '2026-12-17T08:30:00.000Z',
            'previewSignedUrl': null,
          },
        ]),
      });

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            home: const LicenseCertificateScreen(orderId: 'ord-off'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('TERVERIFIKASI'), findsOneWidget);
      expect(find.text('RPK-2026-OFF999'), findsOneWidget);
      expect(
        find.text('Mode Offline — menampilkan sertifikat tersimpan'),
        findsOneWidget,
      );

      await tester.tap(find.text('Salin'));
      await tester.pump();
      expect(copiedText, 'RPK-2026-OFF999');
      expect(find.text('Disalin'), findsOneWidget);
      expect(find.text('Kode lisensi disalin'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Salin'), findsOneWidget);
    });

    testWidgets('ActivityScreen switches between Koleksi Saya and Pesanan Masuk',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final authProvider = AuthProvider(repository: _StubAuthRepository());
      await authProvider.initialize();

      final collectionProvider = CollectionProvider(
        repository: _StubCollectionRepository(),
      );
      final ordersProvider = IncomingOrdersProvider(
        repository: _StubOrdersRepository(const []),
      );
      final reviewProvider = ReviewProvider(repository: _StubReviewRepository());

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ChangeNotifierProvider<AuthProvider>.value(
            value: authProvider,
            child: MaterialApp(
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: ThemeMode.dark,
              home: ActivityScreen(
                collectionProvider: collectionProvider,
                incomingOrdersProvider: ordersProvider,
                reviewProvider: reviewProvider,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Koleksi'), findsOneWidget);

      await tester.tap(find.text('Pesanan Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Belum Ada Pesanan Masuk'), findsOneWidget);

      authProvider.dispose();
      collectionProvider.dispose();
      ordersProvider.dispose();
      reviewProvider.dispose();
    });

    testWidgets(
        'U06: shows archived badge, QR code, and online license verification result',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      Uri? downloadedUri;
      final collectionRepo = _StubCollectionRepository(
        orders: [
          OrderModel(
            id: 'ord-arc',
            artworkId: 'art-arc',
            buyerId: 'buyer-1',
            creatorId: 'creator-1',
            amount: 80000,
            status: 'approved',
            licenseCode: 'RPK-2026-ARC789',
            artworkTitle: 'Poster Klasik Arsip',
            artworkLicenseType: 'commercial',
            artworkStatus: 'archived',
            creatorName: 'Rendi Wija Kusuma',
            buyerName: 'Rama Putra',
            verifiedAt: DateTime.utc(2026, 12, 18, 7, 0),
          ),
        ],
        verifyResult: LicenseVerificationResult(
          isValid: true,
          licenseCode: 'RPK-2026-ARC789',
          artworkTitle: 'Poster Klasik Arsip',
          licenseType: 'commercial',
          creatorName: 'Rendi Wija Kusuma',
          buyerMaskedName: 'R********a',
          verifiedAt: DateTime.utc(2026, 12, 18, 7, 0),
        ),
      );
      final collectionProvider = CollectionProvider(repository: collectionRepo);
      final reviewProvider = ReviewProvider(repository: _StubReviewRepository());

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider<CollectionProvider>.value(
                value: collectionProvider,
              ),
              ChangeNotifierProvider<ReviewProvider>.value(
                value: reviewProvider,
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: CollectionScreen(
                buyerId: 'buyer-1',
                showAppBar: true,
                onLaunchDownloadUrl: (uri) async {
                  downloadedUri = uri;
                  return true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Karya terarsip tetap tampil dengan badge Diarsipkan & tetap bisa diunduh
      expect(find.text('Poster Klasik Arsip'), findsOneWidget);
      expect(find.text('Diarsipkan'), findsOneWidget);
      await tester.tap(find.text('Unduh File Asli'));
      await tester.pumpAndSettle();
      expect(downloadedUri?.toString(), contains('art-arc/master.zip'));

      // Buka LicenseCertificateScreen dengan repository stub untuk uji verifikasi online
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: LicenseCertificateScreen.fromOrder(
              collectionRepo.orders.first,
              repository: collectionRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Diarsipkan oleh kreator (hak akses Anda tetap aktif)'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('QR Verifikasi Lisensi'));
      expect(find.text('verify.rupaka.id/RPK-2026-ARC789'), findsOneWidget);

      await tester.ensureVisible(find.text('Verifikasi Keaslian'));
      await tester.tap(find.text('Verifikasi Keaslian'));
      await tester.pumpAndSettle();
      expect(collectionRepo.verifyCalls, 1);
      expect(find.text('Lisensi Valid di Server Rupaka'), findsOneWidget);
      expect(find.text('R********a'), findsOneWidget);

      // Uji kode tidak valid (tunggu/bersihkan floating SnackBar yang menutupi tombol bawah)
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Verifikasi Keaslian'));
      collectionRepo.verifyResult = const LicenseVerificationResult(
        isValid: false,
        licenseCode: 'RPK-2026-ARC789',
      );
      await tester.tap(find.text('Verifikasi Keaslian'));
      await tester.pumpAndSettle();
      expect(find.text('Kode Lisensi Tidak Valid'), findsOneWidget);

      // Uji mode offline: tombol nonaktif & tidak memanggil RPC
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: LicenseCertificateScreen.fromOrder(
              collectionRepo.orders.first,
              key: const ValueKey('offline-cert'),
              isOffline: true,
              repository: collectionRepo,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Verifikasi Keaslian'));
      await tester.tap(find.text('Verifikasi Keaslian'));
      await tester.pump();
      expect(collectionRepo.verifyCalls, 2);
      expect(
        find.text('Verifikasi keaslian online memerlukan koneksi internet.'),
        findsOneWidget,
      );

      collectionProvider.dispose();
      reviewProvider.dispose();
    });
  });
}
