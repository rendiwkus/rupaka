import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/services/media_picker_service.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/data/detail_checkout_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/providers/artwork_detail_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/detail_checkout/presentation/providers/checkout_provider.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';
import 'package:project_uas_pemrograman_mobile/models/order_model.dart';
import 'package:project_uas_pemrograman_mobile/models/review_model.dart';

class _FakeDetailRepository extends DetailCheckoutRepository {
  _FakeDetailRepository({
    this.fakeUserId = 'buyer-1',
    required this.artwork,
    this.initialOrder,
    this.recommendations = const [],
    this.creatorQrisSignedUrl,
  });

  final String? fakeUserId;
  final ArtworkModel artwork;
  final OrderModel? initialOrder;
  final List<ArtworkModel> recommendations;
  final String? creatorQrisSignedUrl;

  bool claimCalled = false;
  bool submitCalled = false;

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
    return initialOrder;
  }

  @override
  Future<List<ReviewModel>> fetchArtworkReviews(String artworkId) async {
    return const [];
  }

  @override
  Future<OrderModel> claimFreeArtwork(String artworkId) async {
    claimCalled = true;
    return OrderModel(
      id: 'order-free-1',
      artworkId: artworkId,
      buyerId: fakeUserId ?? 'buyer-1',
      creatorId: artwork.creatorId,
      amount: 0,
      status: 'approved',
      licenseCode: 'RPK-2026-A7K9M2',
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

  @override
  Future<OrderModel> submitPaidOrder({
    required ArtworkModel artwork,
    required File proofImage,
    String? proofFileName,
  }) async {
    submitCalled = true;
    return OrderModel(
      id: 'order-paid-1',
      artworkId: artwork.id,
      buyerId: fakeUserId ?? 'buyer-1',
      creatorId: artwork.creatorId,
      amount: artwork.price,
      paymentProofUrl: 'payment-proofs/order-paid-1/proof.png',
      status: 'pending',
    );
  }
}

class _FakeMediaPickerService extends MediaPickerService {
  _FakeMediaPickerService({this.fileToReturn, this.errorToThrow});

  final PickedMediaFile? fileToReturn;
  final Object? errorToThrow;

  @override
  Future<PickedMediaFile?> pickImage({
    required ImageSource source,
    int imageQuality = 90,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    return fileToReturn;
  }
}

ArtworkModel _sampleArtwork({
  String id = 'art-1',
  String creatorId = 'creator-1',
  String licenseType = 'commercial',
  int price = 50000,
  String status = 'active',
  String? qrisPath = 'qris/creator-1/qris.png',
}) {
  return ArtworkModel(
    id: id,
    creatorId: creatorId,
    title: 'Poster Tari Bali Kontemporer',
    description: 'Ilustrasi vektor resolusi tinggi siap cetak.',
    category: 'ilustrasi',
    licenseType: licenseType,
    price: price,
    previewUrl: 'previews/$id/cover.png',
    status: status,
    creatorName: 'Gena Anggarani',
    creatorUsername: 'gena_art',
    creatorCity: 'Singaraja',
    creatorQrisImageUrl: qrisPath,
  );
}

void main() {
  group('T16-T20 ArtworkDetailProvider', () {
    test('enforces diagonal watermark only for paid unowned artworks',
        () async {
      final paidRepo = _FakeDetailRepository(
        fakeUserId: 'buyer-1',
        artwork: _sampleArtwork(licenseType: 'commercial', price: 75000),
      );
      final paidProvider = ArtworkDetailProvider(repository: paidRepo);
      await paidProvider.loadDetail('art-1');
      expect(paidProvider.shouldShowWatermark, isTrue);

      // Pemilik karya tidak melihat watermark
      final ownerRepo = _FakeDetailRepository(
        fakeUserId: 'creator-1',
        artwork: _sampleArtwork(licenseType: 'exclusive', price: 150000),
      );
      final ownerProvider = ArtworkDetailProvider(repository: ownerRepo);
      await ownerProvider.loadDetail('art-1');
      expect(ownerProvider.isOwner, isTrue);
      expect(ownerProvider.shouldShowWatermark, isFalse);

      // Pembeli dengan order approved tidak melihat watermark
      final approvedRepo = _FakeDetailRepository(
        fakeUserId: 'buyer-1',
        artwork: _sampleArtwork(licenseType: 'exclusive', price: 150000),
        initialOrder: const OrderModel(
          id: 'o-1',
          artworkId: 'art-1',
          buyerId: 'buyer-1',
          creatorId: 'creator-1',
          amount: 150000,
          status: 'approved',
          licenseCode: 'RPK-2026-K9M2P4',
        ),
      );
      final approvedProvider = ArtworkDetailProvider(repository: approvedRepo);
      await approvedProvider.loadDetail('art-1');
      expect(approvedProvider.hasApprovedOrder, isTrue);
      expect(approvedProvider.shouldShowWatermark, isFalse);

      // Karya personal gratis tidak memakai watermark
      final freeRepo = _FakeDetailRepository(
        fakeUserId: 'buyer-1',
        artwork: _sampleArtwork(licenseType: 'personal', price: 0),
      );
      final freeProvider = ArtworkDetailProvider(repository: freeRepo);
      await freeProvider.loadDetail('art-1');
      expect(freeProvider.shouldShowWatermark, isFalse);
    });

    test('claimFreeArtwork calls RPC, loads recommendations & notifies safely',
        () async {
      String? notifiedTitle;
      String? notifiedBody;

      final repo = _FakeDetailRepository(
        fakeUserId: 'buyer-1',
        artwork: _sampleArtwork(licenseType: 'personal', price: 0),
        creatorQrisSignedUrl: 'https://example.com/qris.png',
        recommendations: [
          _sampleArtwork(id: 'art-2', licenseType: 'commercial', price: 45000),
        ],
      );

      final provider = ArtworkDetailProvider(
        repository: repo,
        requestNotificationPermission: () async => true,
        sendNotification: ({
          required int id,
          required String title,
          required String body,
          String? payload,
        }) async {
          notifiedTitle = title;
          notifiedBody = body;
        },
      );

      await provider.loadDetail('art-1');
      final order = await provider.claimFreeArtwork();

      expect(repo.claimCalled, isTrue);
      expect(order, isNotNull);
      expect(order!.licenseCode, 'RPK-2026-A7K9M2');
      expect(provider.hasApprovedOrder, isTrue);
      expect(provider.paidRecommendations, hasLength(1));
      expect(notifiedTitle, 'Klaim Karya Berhasil');
      expect(notifiedBody, contains('RPK-2026-A7K9M2'));
      expect(notifiedBody, contains('Poster Tari Bali Kontemporer'));
    });

    test('claimFreeArtwork succeeds even when notification permission is denied',
        () async {
      var notificationSent = false;
      final repo = _FakeDetailRepository(
        fakeUserId: 'buyer-1',
        artwork: _sampleArtwork(licenseType: 'personal', price: 0),
      );

      final provider = ArtworkDetailProvider(
        repository: repo,
        requestNotificationPermission: () async => false,
        sendNotification: ({
          required int id,
          required String title,
          required String body,
          String? payload,
        }) async {
          notificationSent = true;
        },
      );

      await provider.loadDetail('art-1');
      final order = await provider.claimFreeArtwork();

      expect(order, isNotNull);
      expect(provider.hasApprovedOrder, isTrue);
      expect(notificationSent, isFalse);
    });
  });

  group('T19-T20 CheckoutProvider', () {
    test('blocks checkout when artwork sold_out or creator QRIS missing', () {
      final soldOutProvider = CheckoutProvider(
        artwork: _sampleArtwork(status: 'sold_out'),
        qrisSignedUrl: 'https://example.com/qris.png',
      );
      expect(soldOutProvider.canCheckout, isFalse);
      expect(soldOutProvider.canSubmit, isFalse);

      final missingQrisProvider = CheckoutProvider(
        artwork: _sampleArtwork(status: 'active', qrisPath: null),
        qrisSignedUrl: null,
      );
      expect(missingQrisProvider.hasCreatorQris, isFalse);
      expect(missingQrisProvider.canCheckout, isFalse);
    });

    test('validates picked proof error and submits paid order with notification',
        () async {
      String? notifiedTitle;
      String? notifiedBody;
      final tempFile = File('${Directory.systemTemp.path}/rupaka_proof.png');
      final picked = PickedMediaFile(
        file: tempFile,
        fileName: 'rupaka_proof.png',
        extension: 'png',
        sizeBytes: 1024,
      );

      final failingPicker = _FakeMediaPickerService(
        errorToThrow: const MediaValidationException(
          'Ukuran gambar melebihi batas maksimal 5 MB.',
        ),
      );
      final validPicker = _FakeMediaPickerService(fileToReturn: picked);
      final repo = _FakeDetailRepository(
        artwork: _sampleArtwork(status: 'active'),
        creatorQrisSignedUrl: 'https://example.com/qris.png',
      );

      final errorProvider = CheckoutProvider(
        artwork: repo.artwork,
        qrisSignedUrl: 'https://example.com/qris.png',
        repository: repo,
        mediaPickerService: failingPicker,
      );
      await errorProvider.pickProofImage(ImageSource.gallery);
      expect(errorProvider.errorMessage, contains('5 MB'));
      expect(errorProvider.canSubmit, isFalse);

      final okProvider = CheckoutProvider(
        artwork: repo.artwork,
        qrisSignedUrl: 'https://example.com/qris.png',
        repository: repo,
        mediaPickerService: validPicker,
        requestNotificationPermission: () async => true,
        sendNotification: ({
          required int id,
          required String title,
          required String body,
          String? payload,
        }) async {
          notifiedTitle = title;
          notifiedBody = body;
        },
      );

      await okProvider.pickProofImage(ImageSource.gallery);
      expect(okProvider.canSubmit, isTrue);

      final order = await okProvider.submitPaymentProof();
      expect(repo.submitCalled, isTrue);
      expect(order, isNotNull);
      expect(order!.isPending, isTrue);
      expect(notifiedTitle, 'Bukti Pembayaran Terkirim');
      expect(notifiedBody, contains('menunggu verifikasi kreator'));
    });
  });

  group('U05 hardening: error mapping & payment-proof cleanup', () {
    test('maps U01 Postgrest, Storage, and timeout errors to Indonesian', () {
      const repo = DetailCheckoutRepository();
      expect(
        repo.mapErrorMessage(
          const PostgrestException(
            message:
                'duplicate key value violates unique constraint "idx_orders_unique_active_buyer"',
            code: '23505',
          ),
        ),
        contains('pesanan aktif'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(
            message:
                'Anda masih memiliki 5 pesanan menunggu verifikasi. Tunggu konfirmasi kreator terlebih dahulu.',
            code: 'P0001',
          ),
        ),
        contains('5 pesanan'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(
            message: 'new row violates row-level security policy for table "orders"',
            code: '42501',
          ),
        ),
        contains('QRIS'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(message: 'deadlock detected', code: '40P01'),
        ),
        contains('antrean transaksi'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(message: 'invalid uuid', code: '22P02'),
        ),
        contains('Format data'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(
            message: 'violates check constraint "orders_buyer_not_creator"',
            code: '23514',
          ),
        ),
        contains('karya Anda sendiri'),
      );
      expect(
        repo.mapErrorMessage(
          const StorageException('Payload too large', statusCode: '413'),
        ),
        contains('5 MB'),
      );
      expect(
        repo.mapErrorMessage(
          const StorageException('The resource already exists',
              statusCode: '409'),
        ),
        contains('tidak dapat ditimpa'),
      );
      expect(
        repo.mapErrorMessage(
          const StorageException('row-level security', statusCode: '403'),
        ),
        contains('Izin unggah'),
      );
      expect(
        repo.mapErrorMessage(TimeoutException('timeout')),
        contains('Koneksi internet bermasalah'),
      );
    });

    test('removes uploaded payment proof with upsert=false when order insert fails',
        () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final tempDir = await Directory.systemTemp.createTemp('rupaka_u05_');
      final proofFile = File('${tempDir.path}/bukti.png')
        ..writeAsBytesSync([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      String? uploadedPath;
      String? upsertHeader;
      final removedPaths = <String>[];

      server.listen((request) async {
        final path = request.uri.path;
        final isUpload = request.method == 'POST' &&
            path.startsWith('/storage/v1/object/rupaka-media/payment-proofs/');
        final body = isUpload
            ? ''
            : await utf8.decoder.bind(request).join();
        if (isUpload) {
          await request.drain<void>();
        }
        request.response.headers.contentType = ContentType.json;

        if (isUpload) {
          uploadedPath =
              path.replaceFirst('/storage/v1/object/rupaka-media/', '');
          upsertHeader = request.headers.value('x-upsert');
          request.response.statusCode = 200;
          request.response.write(jsonEncode({'Key': 'rupaka-media/$uploadedPath'}));
        } else if (request.method == 'POST' && path == '/rest/v1/orders') {
          request.response.statusCode = 409;
          request.response.write(jsonEncode({
            'code': '23505',
            'message':
                'duplicate key value violates unique constraint "idx_orders_unique_active_buyer"',
          }));
        } else if (request.method == 'DELETE' &&
            path == '/storage/v1/object/rupaka-media') {
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          removedPaths.addAll(
            (decoded['prefixes'] as List<dynamic>).cast<String>(),
          );
          request.response.statusCode = 200;
          request.response.write('[]');
        } else {
          request.response.statusCode = 404;
        }
        await request.response.close();
      });

      final repo = _ClientBackedDetailRepository(
        client: client,
        userId: '22222222-2222-4222-8222-222222222222',
      );
      await expectLater(
        () => repo.submitPaidOrder(
          artwork: _sampleArtwork(
            id: '33333333-3333-4333-8333-333333333333',
            creatorId: '44444444-4444-4444-8444-444444444444',
          ),
          proofImage: proofFile,
          proofFileName: 'bukti.png',
        ),
        throwsA(isA<PostgrestException>()),
      );

      expect(uploadedPath, isNotNull);
      expect(upsertHeader, 'false');
      expect(removedPaths, equals([uploadedPath]));
    });
  });
}

class _ClientBackedDetailRepository extends DetailCheckoutRepository {
  const _ClientBackedDetailRepository({
    required super.client,
    required this.userId,
  });

  final String userId;

  @override
  String? get currentUserId => userId;
}
