import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/collection_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/orders_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/data/review_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/collection_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/incoming_orders_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/orders_collection/presentation/providers/review_provider.dart';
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
}
