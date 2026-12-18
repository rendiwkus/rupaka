import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/collection_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/orders_collection_helpers.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/orders_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/review_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/collection_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/incoming_orders_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/review_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/widgets/license_qr_code.dart';
import 'package:project_uas_pemrograman_mobile/models/order_model.dart';
import 'package:project_uas_pemrograman_mobile/models/review_model.dart';

class _FakeOrdersRepository extends OrdersRepository {
  _FakeOrdersRepository({required this.initialOrders});

  List<OrderModel> initialOrders;
  bool failOnRefresh = false;
  int rejectCalls = 0;
  String? lastApprovedOrderId;
  String? lastRejectedReason;

  @override
  Future<List<OrderModel>> fetchIncomingOrders(String creatorId) async {
    if (failOnRefresh) {
      throw Exception('SocketException: Network is unreachable');
    }
    return List<OrderModel>.from(initialOrders);
  }

  @override
  Future<OrderModel> approveOrder(String orderId) async {
    lastApprovedOrderId = orderId;
    return OrderModel(
      id: orderId,
      artworkId: 'art-1',
      buyerId: 'buyer-1',
      creatorId: 'creator-1',
      amount: 150000,
      status: OrderStatus.approved.value,
      licenseCode: 'RPK-2026-A7K9M2',
      verifiedAt: DateTime.utc(2026, 12, 17, 10, 0),
    );
  }

  @override
  Future<OrderModel> rejectOrder(String orderId, String reason) async {
    rejectCalls++;
    lastRejectedReason = reason;
    return OrderModel(
      id: orderId,
      artworkId: 'art-2',
      buyerId: 'buyer-3',
      creatorId: 'creator-1',
      amount: 50000,
      status: OrderStatus.rejected.value,
      rejectionReason: reason,
      verifiedAt: DateTime.utc(2026, 12, 17, 10, 5),
    );
  }
}

class _FakeCollectionRepository extends CollectionRepository {
  _FakeCollectionRepository({this.orders = const []});

  List<OrderModel> orders;
  Object? fetchError;
  LicenseVerificationResult? verifyResult;
  Object? verifyError;
  String? lastVerifiedCode;
  final String downloadUrl =
      'https://example.supabase.co/signed/asset.zip?token=abc';

  @override
  Future<List<OrderModel>> fetchMyCollection(String buyerId) async {
    if (fetchError != null) throw fetchError!;
    return orders;
  }

  @override
  Future<String> getSecureDownloadUrl(String artworkId) async {
    return downloadUrl;
  }

  @override
  Future<LicenseVerificationResult> verifyLicenseCode(
    String licenseCode,
  ) async {
    lastVerifiedCode = licenseCode;
    if (verifyError != null) throw verifyError!;
    return verifyResult ??
        LicenseVerificationResult(isValid: false, licenseCode: licenseCode);
  }
}

class _FakeReviewRepository extends ReviewRepository {
  _FakeReviewRepository();

  final Set<String> reviewedIds = const {};
  Object? submitError;
  int submitCalls = 0;

  @override
  Future<Set<String>> fetchReviewedOrderIds(String buyerId) async {
    return reviewedIds;
  }

  @override
  Future<bool> hasReviewedOrder(String orderId) async {
    return reviewedIds.contains(orderId);
  }

  @override
  Future<ReviewModel> submitReview({
    required String artworkId,
    required String orderId,
    required String buyerId,
    required int rating,
    required String comment,
  }) async {
    submitCalls++;
    if (submitError != null) throw submitError!;
    return ReviewModel(
      id: 'rev-1',
      artworkId: artworkId,
      orderId: orderId,
      buyerId: buyerId,
      rating: rating,
      comment: comment,
      createdAt: DateTime.utc(2026, 12, 17, 11, 0),
    );
  }
}

void main() {
  group('OfflineCertificate & CollectionRepository cache (T24)', () {
    test('serializes exact SDD keys and isolates cache by buyerId', () async {
      SharedPreferences.setMockInitialValues({});
      const repo = CollectionRepository();

      final certA = OfflineCertificate(
        orderId: 'ord-a',
        licenseCode: 'RPK-2026-K9M2P4',
        artworkTitle: 'Poster Tari Kecak',
        creatorName: 'Rendi',
        buyerName: 'Alit',
        licenseType: 'commercial',
        verifiedAt: DateTime.utc(2026, 12, 17, 8, 30),
        previewSignedUrl: 'https://example.com/preview.png',
        artworkId: 'art-a',
        buyerId: 'buyer-a',
      );
      final certB = OfflineCertificate(
        orderId: 'ord-b',
        licenseCode: 'RPK-2026-X3Y4Z5',
        artworkTitle: 'Preset Senja Bali',
        creatorName: 'Gena',
        buyerName: 'Tri',
        licenseType: 'personal',
        buyerId: 'buyer-b',
      );

      final json = certA.toJson();
      expect(
        json.keys,
        containsAll([
          'orderId',
          'licenseCode',
          'artworkTitle',
          'creatorName',
          'buyerName',
          'licenseType',
          'verifiedAt',
          'previewSignedUrl',
        ]),
      );

      await repo.saveOfflineCertificates([certA, certB]);
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.prefOfflineCertsKey);
      expect(raw, isNotNull);
      expect((jsonDecode(raw!) as List).length, 2);

      final loadedA = await repo.loadOfflineCertificates(buyerId: 'buyer-a');
      expect(loadedA.map((c) => c.orderId).toList(), ['ord-a']);
      expect(loadedA.first.licenseCode, 'RPK-2026-K9M2P4');
    });

    test('parses legacy 8-key SDD cache and ignores corrupted JSON', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefOfflineCertsKey: jsonEncode([
          {
            'orderId': 'ord-legacy',
            'licenseCode': 'RPK-2026-LMN456',
            'artworkTitle': 'E-Book Tipografi',
            'creatorName': 'Brilianta',
            'buyerName': 'Alit',
            'licenseType': 'personal',
            'verifiedAt': '2026-12-17T08:00:00.000Z',
            'previewSignedUrl': null,
          },
        ]),
      });
      const repo = CollectionRepository();
      final loaded = await repo.loadOfflineCertificates(buyerId: 'buyer-a');
      expect(loaded.length, 1);
      expect(loaded.first.artworkTitle, 'E-Book Tipografi');

      SharedPreferences.setMockInitialValues({
        AppConstants.prefOfflineCertsKey: '{not-valid-json',
      });
      expect(await repo.loadOfflineCertificates(), isEmpty);
    });
  });

  group('IncomingOrdersProvider (T21–T22)', () {
    test('filters orders and enforces rejection reason length >= 5', () async {
      final repo = _FakeOrdersRepository(
        initialOrders: const [
          OrderModel(
            id: 'ord-1',
            artworkId: 'art-1',
            buyerId: 'buyer-1',
            creatorId: 'creator-1',
            amount: 150000,
            status: 'pending',
            artworkTitle: 'Ilustrasi Barong',
            artworkLicenseType: 'exclusive',
            buyerName: 'Pembeli Satu',
          ),
          OrderModel(
            id: 'ord-2',
            artworkId: 'art-1',
            buyerId: 'buyer-2',
            creatorId: 'creator-1',
            amount: 150000,
            status: 'pending',
            artworkTitle: 'Ilustrasi Barong',
            artworkLicenseType: 'exclusive',
            buyerName: 'Pembeli Dua',
          ),
          OrderModel(
            id: 'ord-3',
            artworkId: 'art-2',
            buyerId: 'buyer-3',
            creatorId: 'creator-1',
            amount: 50000,
            status: 'pending',
            artworkTitle: 'Template Portofolio',
            artworkLicenseType: 'commercial',
            buyerName: 'Pembeli Tiga',
          ),
        ],
      );

      final provider = IncomingOrdersProvider(repository: repo);
      await provider.loadOrders('creator-1');
      expect(provider.countForFilter('all'), 3);
      expect(provider.countForFilter('pending'), 3);

      // Alasan < 5 karakter ditolak sebelum memanggil RPC
      final shortReject = await provider.rejectOrder('ord-3', '  abc ');
      expect(shortReject, isNull);
      expect(repo.rejectCalls, 0);
      expect(provider.actionErrorMessage, contains('minimal 5 karakter'));

      // Alasan valid di-trim dan memanggil RPC
      repo.failOnRefresh = true;
      final rejected =
          await provider.rejectOrder('ord-3', '  Nominal kurang  ');
      expect(rejected?.isRejected, isTrue);
      expect(repo.rejectCalls, 1);
      expect(repo.lastRejectedReason, 'Nominal kurang');

      // Approve eksklusif otomatis menandai karya sold_out & menolak order pending lain
      final approved = await provider.approveOrder('ord-1');
      expect(approved?.isApproved, isTrue);
      expect(approved?.licenseCode, 'RPK-2026-A7K9M2');
      expect(repo.lastApprovedOrderId, 'ord-1');

      provider.setStatusFilter('rejected');
      expect(
        provider.filteredOrders.map((o) => o.id),
        containsAll(['ord-2', 'ord-3']),
      );
      final competing = provider.orders.firstWhere((o) => o.id == 'ord-2');
      expect(competing.rejectionReason, contains('terjual kepada pembeli lain'));

      provider.dispose();
    });
  });

  group('CollectionProvider (T23–T24)', () {
    test('caches online fetch and falls back to offline cache on network error',
        () async {
      SharedPreferences.setMockInitialValues({});
      final repo = _FakeCollectionRepository(
        orders: [
          OrderModel(
            id: 'ord-10',
            artworkId: 'art-10',
            buyerId: 'buyer-1',
            creatorId: 'creator-1',
            amount: 0,
            status: 'approved',
            licenseCode: 'RPK-2026-FREE99',
            artworkTitle: 'Ikon Minimalis',
            artworkLicenseType: 'personal',
            creatorName: 'Rendi',
            buyerName: 'Alit',
            verifiedAt: DateTime.utc(2026, 12, 17, 9, 0),
          ),
        ],
      );

      final provider = CollectionProvider(repository: repo);
      await provider.loadCollection('buyer-1');
      expect(provider.isOffline, isFalse);
      expect(provider.items.length, 1);

      final url = await provider.requestDownloadUrl(
        orderId: 'ord-10',
        artworkId: 'art-10',
      );
      expect(url, contains('signed/asset.zip'));

      repo.fetchError = Exception('SocketException: Failed host lookup');
      await provider.loadCollection('buyer-1');
      expect(provider.isOffline, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.items.length, 1);
      expect(provider.items.first.licenseCode, 'RPK-2026-FREE99');

      final offlineUrl = await provider.requestDownloadUrl(
        orderId: 'ord-10',
        artworkId: 'art-10',
      );
      expect(offlineUrl, isNull);
      expect(provider.actionErrorMessage, contains('koneksi internet'));

      // Offline dengan cache kosong menampilkan error offline informatif
      SharedPreferences.setMockInitialValues({});
      await provider.loadCollection('buyer-2');
      expect(provider.isOffline, isTrue);
      expect(provider.items, isEmpty);
      expect(provider.errorMessage, contains('offline'));

      provider.dispose();
    });
  });

  group('ReviewProvider (T25)', () {
    test('validates rating & comment, submits review, and handles duplicate 23505',
        () async {
      final repo = _FakeReviewRepository();
      final provider = ReviewProvider(repository: repo);

      expect(
        await provider.submitReview(
          artworkId: 'art-1',
          orderId: 'ord-1',
          buyerId: 'buyer-1',
          rating: 0,
          comment: 'Bagus sekali',
        ),
        isNull,
      );
      expect(
        await provider.submitReview(
          artworkId: 'art-1',
          orderId: 'ord-1',
          buyerId: 'buyer-1',
          rating: 5,
          comment: 'ok',
        ),
        isNull,
      );
      expect(repo.submitCalls, 0);

      final created = await provider.submitReview(
        artworkId: 'art-1',
        orderId: 'ord-1',
        buyerId: 'buyer-1',
        rating: 5,
        comment: 'File ZIP sangat rapi dan resolusi tinggi.',
      );
      expect(created?.rating, 5);
      expect(provider.isOrderReviewed('ord-1'), isTrue);

      repo.submitError = const PostgrestException(
        message: 'duplicate key value',
        code: '23505',
      );
      final duplicate = await provider.submitReview(
        artworkId: 'art-2',
        orderId: 'ord-2',
        buyerId: 'buyer-1',
        rating: 4,
        comment: 'Sudah pernah diulas sebelumnya.',
      );
      expect(duplicate, isNull);
      expect(provider.isOrderReviewed('ord-2'), isTrue);
      expect(provider.errorMessage, contains('sudah pernah'));

      provider.dispose();
    });
  });

  group('U06 Hardening: Verify License, Archived Cache, QR & Error Mapping',
      () {
    test('QrMatrix generates valid ISO/IEC 18004 Version 4-L with zero RS syndromes',
        () {
      expect(QrMatrix.computeFormatBits(0), 0x77C4);
      expect(QrMatrix.encodeVersion4L(''), isNull);
      expect(QrMatrix.encodeVersion4L('x' * 79), isNull);

      final url = CollectionRepository.buildVerificationUrl('rpk-2026-a7k9m2');
      expect(url, 'https://verify.rupaka.id/RPK-2026-A7K9M2');

      final matrix = QrMatrix.encodeVersion4L(url);
      expect(matrix, isNotNull);
      expect(matrix!.size, 33);
      expect(matrix.codewords.length, 100);

      // Verifikasi pola finder, alignment (26,26), dark module (25,8), dan timing
      expect(matrix.isDark(3, 3), isTrue);
      expect(matrix.isDark(3, 29), isTrue);
      expect(matrix.isDark(29, 3), isTrue);
      expect(matrix.isDark(26, 26), isTrue);
      expect(matrix.isDark(25, 8), isTrue);
      expect(matrix.isDark(6, 8), isTrue);
      expect(matrix.isDark(6, 9), isFalse);

      // Verifikasi 20 sindrom Reed-Solomon GF(256) bernilai 0
      var root = 1;
      for (var k = 0; k < QrMatrix.ecCodewords; k++) {
        var acc = 0;
        for (final cw in matrix.codewords) {
          acc = QrMatrix.gfMul(acc, root) ^ cw;
        }
        expect(acc, 0, reason: 'Syndrom RS root alpha^$k harus 0');
        root = QrMatrix.gfMul(root, 0x02);
      }

      // Decode ulang payload byte mode dari codeword
      final cw = matrix.codewords;
      final mode = cw[0] >> 4;
      final length = ((cw[0] & 0x0F) << 4) | (cw[1] >> 4);
      expect(mode, 0x4);
      expect(length, url.length);
      final decoded = <int>[];
      for (var i = 0; i < length; i++) {
        decoded.add(((cw[i + 1] & 0x0F) << 4) | (cw[i + 2] >> 4));
      }
      expect(utf8.decode(decoded), url);
    });

    test('verifies license code, preserves archived status & clears provider state',
        () async {
      final repo = _FakeCollectionRepository()
        ..verifyResult = LicenseVerificationResult.fromJson({
          'is_valid': true,
          'license_code': 'RPK-2026-A7K9M2',
          'artwork_title': 'Ilustrasi Arsip',
          'license_type': 'commercial',
          'creator_name': 'Rendi',
          'buyer_masked_name': 'A**t',
          'verified_at': '2026-12-18T07:00:00.000Z',
        });

      final collection = CollectionProvider(repository: repo);
      final verified = await collection.verifyLicenseCode('RPK-2026-A7K9M2');
      expect(verified?.isValid, isTrue);
      expect(verified?.buyerMaskedName, 'A**t');
      expect(repo.lastVerifiedCode, 'RPK-2026-A7K9M2');

      repo.verifyError = Exception('SocketException: Failed host lookup');
      final failed = await collection.verifyLicenseCode('RPK-2026-A7K9M2');
      expect(failed, isNull);
      expect(collection.verificationError, contains('koneksi internet'));

      final archivedCert = OfflineCertificate.fromOrder(
        const OrderModel(
          id: 'ord-arc',
          artworkId: 'art-arc',
          buyerId: 'buyer-1',
          creatorId: 'creator-1',
          amount: 50000,
          status: 'approved',
          licenseCode: 'RPK-2026-ARC123',
          artworkTitle: 'Karya Lama',
          artworkStatus: 'archived',
        ),
      );
      expect(archivedCert.isArtworkArchived, isTrue);
      final restored = OfflineCertificate.fromJson(archivedCert.toJson());
      expect(restored.isArtworkArchived, isTrue);
      expect(restored.toOrderModel(buyerId: 'buyer-1').artworkStatus, 'archived');

      // clearState reset seluruh provider (SEC-13)
      collection.clearState();
      expect(collection.items, isEmpty);
      expect(collection.verificationResult, isNull);
      expect(collection.verificationError, isNull);

      final ordersProvider = IncomingOrdersProvider(
        repository: _FakeOrdersRepository(initialOrders: const []),
      );
      final tooLong = await ordersProvider.rejectOrder('ord-1', 'a' * 501);
      expect(tooLong, isNull);
      expect(ordersProvider.actionErrorMessage, contains('maksimal 500'));
      ordersProvider.clearState();
      expect(ordersProvider.actionErrorMessage, isNull);

      final reviewProvider = ReviewProvider(repository: _FakeReviewRepository());
      final tooLongComment = await reviewProvider.submitReview(
        artworkId: 'a',
        orderId: 'o',
        buyerId: 'b',
        rating: 5,
        comment: 'x' * 1001,
      );
      expect(tooLongComment, isNull);
      expect(reviewProvider.errorMessage, contains('maksimal 1000'));
      reviewProvider.clearState();
      expect(reviewProvider.errorMessage, isNull);

      expect(
        mapSupabaseFeatureError(
          const PostgrestException(message: 'deadlock', code: '40P01'),
          fallback: 'err',
        ),
        contains('antrean transaksi'),
      );
      expect(
        mapSupabaseFeatureError(
          const PostgrestException(
            message: 'violates reviews_comment_max_length',
            code: '23514',
          ),
          fallback: 'err',
        ),
        contains('maksimal 1000'),
      );

      collection.dispose();
      ordersProvider.dispose();
      reviewProvider.dispose();
    });
  });
}
