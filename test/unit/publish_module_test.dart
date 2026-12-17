import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:project_uas_pemrograman_mobile/core/constants/app_constants.dart';
import 'package:project_uas_pemrograman_mobile/core/services/media_picker_service.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/data/draft_storage_service.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/data/publish_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/providers/my_artworks_provider.dart';
import 'package:project_uas_pemrograman_mobile/features/publish/presentation/providers/publish_provider.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';

class _FakePublishRepository extends PublishRepository {
  _FakePublishRepository({
    this.qrisInstalled = true,
    this.myArtworks = const [],
  });

  bool qrisInstalled;
  List<ArtworkModel> myArtworks;
  Object? publishError;
  Object? fetchError;
  Object? updateError;
  Object? archiveError;

  int publishCalls = 0;
  int updateCalls = 0;
  int archiveCalls = 0;
  String? lastCity;
  double? lastLatitude;
  double? lastLongitude;

  @override
  Future<bool> hasCreatorQris(String userId) async => qrisInstalled;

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
    publishCalls++;
    lastCity = city;
    lastLatitude = latitude;
    lastLongitude = longitude;

    onProgress?.call(0.33, PublishRepository.stepUploadingPreview);
    onProgress?.call(0.66, PublishRepository.stepUploadingAsset);
    onProgress?.call(0.90, PublishRepository.stepSavingCatalog);

    if (publishError != null) throw publishError!;

    onProgress?.call(1.0, PublishRepository.stepSavingCatalog);
    return ArtworkModel(
      id: 'art-created-1',
      creatorId: creatorId,
      title: title,
      description: description,
      category: category.value,
      licenseType: licenseType.value,
      price: price,
      previewUrl: 'previews/art-created-1/${preview.fileName}',
      status: ArtworkStatus.active.value,
      city: city,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  Future<List<ArtworkModel>> fetchMyArtworks(String creatorId) async {
    if (fetchError != null) throw fetchError!;
    return List<ArtworkModel>.from(myArtworks);
  }

  @override
  Future<ArtworkModel> updateArtworkMetadata(
    String id,
    String title,
    String description,
    int price,
  ) async {
    updateCalls++;
    if (updateError != null) throw updateError!;
    final existing = myArtworks.firstWhere((a) => a.id == id);
    final updated = existing.copyWith(
      title: title,
      description: description,
      price: price,
    );
    myArtworks = myArtworks.map((a) => a.id == id ? updated : a).toList();
    return updated;
  }

  @override
  Future<ArtworkModel> toggleArchiveStatus(
    String id,
    ArtworkStatus newStatus,
  ) async {
    archiveCalls++;
    if (archiveError != null) throw archiveError!;
    final existing = myArtworks.firstWhere((a) => a.id == id);
    final updated = existing.copyWith(status: newStatus.value);
    myArtworks = myArtworks.map((a) => a.id == id ? updated : a).toList();
    return updated;
  }
}

void main() {
  group('PublishRepository validation (T11)', () {
    const repo = PublishRepository();
    final validPreview = PublishMediaFile(
      bytes: Uint8List.fromList([1, 2, 3, 4]),
      fileName: 'preview.png',
    );
    final validAsset = PublishMediaFile(
      bytes: Uint8List.fromList([5, 6, 7, 8]),
      fileName: 'bundle.zip',
    );

    test('rejects invalid title, description, license price, and media files',
        () async {
      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Ab',
          description: 'Deskripsi cukup panjang',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.personal,
          price: 0,
          preview: validPreview,
          asset: validAsset,
        ),
        throwsA(isA<PublishValidationException>()),
      );

      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Judul Karya Valid',
          description: 'Pendek',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.personal,
          price: 0,
          preview: validPreview,
          asset: validAsset,
        ),
        throwsA(isA<PublishValidationException>()),
      );

      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Judul Karya Valid',
          description: 'Deskripsi minimal sepuluh karakter',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.personal,
          price: 5000,
          preview: validPreview,
          asset: validAsset,
        ),
        throwsA(isA<PublishValidationException>()),
      );

      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Judul Karya Valid',
          description: 'Deskripsi minimal sepuluh karakter',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.commercial,
          price: 500,
          preview: validPreview,
          asset: validAsset,
        ),
        throwsA(isA<PublishValidationException>()),
      );

      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Judul Karya Valid',
          description: 'Deskripsi minimal sepuluh karakter',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.personal,
          price: 0,
          preview: PublishMediaFile(
            bytes: Uint8List.fromList([1, 2, 3]),
            fileName: 'animasi.gif',
          ),
          asset: validAsset,
        ),
        throwsA(isA<MediaValidationException>()),
      );

      await expectLater(
        () => repo.publishArtwork(
          creatorId: 'user-tri',
          title: 'Judul Karya Valid',
          description: 'Deskripsi minimal sepuluh karakter',
          category: ArtworkCategory.ilustrasi,
          licenseType: LicenseType.personal,
          price: 0,
          preview: validPreview,
          asset: PublishMediaFile(
            bytes: Uint8List.fromList([1, 2, 3]),
            fileName: 'virus.exe',
          ),
        ),
        throwsA(isA<MediaValidationException>()),
      );
    });

    test('maps storage, postgrest, and network errors to Indonesian', () {
      expect(
        repo.mapErrorMessage(
          const StorageException('Payload too large', statusCode: '413'),
        ),
        contains('5 MB'),
      );
      expect(
        repo.mapErrorMessage(
          const PostgrestException(message: 'violates check', code: '23514'),
        ),
        contains('tidak memenuhi aturan'),
      );
      expect(
        repo.mapErrorMessage(Exception('SocketException: Network unreachable')),
        contains('Tidak ada koneksi internet'),
      );
    });
  });

  group('PublishProvider (T11 & T13)', () {
    test('checks QRIS, emits progress, forwards GPS coordinates, and maps errors',
        () async {
      final repo = _FakePublishRepository(qrisInstalled: false);
      final provider = PublishProvider(repository: repo);

      expect(await provider.checkCreatorQris('user-tri'), isFalse);
      expect(provider.hasCreatorQris, isFalse);

      final created = await provider.publishArtwork(
        creatorId: 'user-tri',
        title: 'Ilustrasi Puri Bali',
        description: 'Ilustrasi vektor resolusi tinggi siap cetak.',
        category: ArtworkCategory.ilustrasi,
        licenseType: LicenseType.personal,
        price: 0,
        preview: PublishMediaFile(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'puri.png',
        ),
        asset: PublishMediaFile(
          bytes: Uint8List.fromList([4, 5, 6]),
          fileName: 'puri.zip',
        ),
        city: 'Singaraja',
        latitude: -8.1120,
        longitude: 115.0882,
      );

      expect(created, isNotNull);
      expect(provider.uploadProgress, 1.0);
      expect(provider.uploadStepLabel, PublishRepository.stepSavingCatalog);
      expect(repo.lastCity, 'Singaraja');
      expect(repo.lastLatitude, -8.1120);
      expect(repo.lastLongitude, 115.0882);

      repo.publishError = Exception('Timed out waiting for server');
      final failed = await provider.publishArtwork(
        creatorId: 'user-tri',
        title: 'Ilustrasi Gagal',
        description: 'Deskripsi panjang untuk menguji error jaringan.',
        category: ArtworkCategory.ilustrasi,
        licenseType: LicenseType.personal,
        price: 0,
        preview: PublishMediaFile(
          bytes: Uint8List.fromList([1, 2, 3]),
          fileName: 'puri.png',
        ),
        asset: PublishMediaFile(
          bytes: Uint8List.fromList([4, 5, 6]),
          fileName: 'puri.zip',
        ),
      );
      expect(failed, isNull);
      expect(provider.uploadProgress, 0.0);
      expect(provider.errorMessage, contains('Tidak ada koneksi internet'));

      provider.dispose();
    });
  });

  group('DraftStorageService (T14)', () {
    test('persists exact SDD JSON keys under rupaka_publish_draft_v1 and clears',
        () async {
      SharedPreferences.setMockInitialValues({});
      const service = DraftStorageService();

      final draft = PublishDraft(
        title: 'Preset Pantai Lovina',
        description: 'Paket 12 preset warna hangat untuk foto senja.',
        category: ArtworkCategory.preset.value,
        licenseType: LicenseType.commercial.value,
        price: 45000,
        city: 'Singaraja',
        latitude: -8.158,
        longitude: 115.025,
        savedAt: DateTime.utc(2026, 12, 17, 9, 30),
      );

      await service.saveDraft(draft);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.prefPublishDraftKey);
      expect(raw, isNotNull);

      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(
        decoded.keys,
        containsAll([
          'title',
          'description',
          'category',
          'licenseType',
          'price',
          'city',
          'latitude',
          'longitude',
          'savedAt',
        ]),
      );

      final loaded = await service.loadDraft();
      expect(loaded, isNotNull);
      expect(loaded!.title, 'Preset Pantai Lovina');
      expect(loaded.categoryEnum, ArtworkCategory.preset);
      expect(loaded.licenseEnum, LicenseType.commercial);
      expect(loaded.price, 45000);
      expect(loaded.city, 'Singaraja');
      expect(loaded.latitude, -8.158);
      expect(loaded.longitude, 115.025);

      await service.clearDraft();
      expect(await service.loadDraft(), isNull);
    });

    test('ignores empty draft and corrupted JSON safely', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.prefPublishDraftKey: '{invalid-json',
      });
      const service = DraftStorageService();
      expect(await service.loadDraft(), isNull);

      final emptyDraft = PublishDraft(
        title: '',
        description: '',
        category: ArtworkCategory.ilustrasi.value,
        licenseType: LicenseType.personal.value,
        price: 0,
        savedAt: DateTime.now(),
      );
      expect(emptyDraft.hasContent, isFalse);
      await service.saveDraft(emptyDraft);
      expect(await service.loadDraft(), isNull);
    });
  });

  group('MyArtworksProvider (T15)', () {
    test('loads artworks, locks sold_out price/archive, and updates active/archived',
        () async {
      final activeCommercial = const ArtworkModel(
        id: 'art-active',
        creatorId: 'user-tri',
        title: 'Template Proposal Kreatif',
        description: 'Template presentasi 30 slide dengan panduan warna.',
        category: 'template',
        licenseType: 'commercial',
        price: 75000,
        previewUrl: 'previews/art-active/cover.png',
        status: 'active',
        city: 'Denpasar',
      );
      final soldOutExclusive = const ArtworkModel(
        id: 'art-sold',
        creatorId: 'user-tri',
        title: 'Lukisan Digital Barong',
        description: 'Karya eksklusif satu pembeli dengan file master berlapis.',
        category: 'ilustrasi',
        licenseType: 'exclusive',
        price: 250000,
        previewUrl: 'previews/art-sold/cover.png',
        status: 'sold_out',
      );

      final repo = _FakePublishRepository(
        myArtworks: [activeCommercial, soldOutExclusive],
      );
      final provider = MyArtworksProvider(repository: repo);

      await provider.loadMyArtworks('user-tri');
      expect(provider.artworks.length, 2);

      // Sold Out dilarang mengubah harga
      final rejectedPriceEdit = await provider.updateMetadata(
        artwork: soldOutExclusive,
        title: 'Lukisan Digital Barong Revisi',
        description: 'Karya eksklusif satu pembeli dengan deskripsi baru.',
        price: 300000,
      );
      expect(rejectedPriceEdit, isNull);
      expect(provider.actionErrorMessage, contains('Sold Out'));
      expect(repo.updateCalls, 0);

      // Sold Out masih boleh update judul/deskripsi dengan harga tetap
      final allowedSoldOutEdit = await provider.updateMetadata(
        artwork: soldOutExclusive,
        title: 'Lukisan Digital Barong (Edisi Arsip)',
        description: 'Karya eksklusif satu pembeli dengan deskripsi diperbarui.',
        price: 250000,
      );
      expect(allowedSoldOutEdit, isNotNull);
      expect(allowedSoldOutEdit!.price, 250000);
      expect(repo.updateCalls, 1);

      // Sold Out dilarang diarsipkan
      final blockedArchive = await provider.toggleArchiveStatus(soldOutExclusive);
      expect(blockedArchive, isNull);
      expect(provider.actionErrorMessage, contains('Sold Out'));
      expect(repo.archiveCalls, 0);

      // Active boleh diarsipkan lalu diaktifkan kembali
      final archived = await provider.toggleArchiveStatus(activeCommercial);
      expect(archived?.isArchived, isTrue);
      expect(repo.archiveCalls, 1);

      final reactivated = await provider.toggleArchiveStatus(archived!);
      expect(reactivated?.isActive, isTrue);
      expect(repo.archiveCalls, 2);

      provider.dispose();
    });
  });
}
