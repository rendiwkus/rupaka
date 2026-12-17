import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_uas_pemrograman_mobile/features/explore/data/explore_cache_service.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';

ArtworkModel _buildArtwork(int index) {
  return ArtworkModel(
    id: 'art-$index',
    creatorId: 'creator-$index',
    title: 'Karya Digital $index',
    description: 'Deskripsi karya $index',
    category: index.isEven ? 'ilustrasi' : 'fotografi',
    licenseType: index.isEven ? 'personal' : 'commercial',
    price: index.isEven ? 0 : 25000,
    previewUrl: 'previews/art-$index/cover.png',
    previewSignedUrl: 'https://example.com/signed/art-$index.png',
    creatorName: 'Kreator $index',
    creatorCity: 'Singaraja',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = ExploreCacheService();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ExploreCacheService (T10)', () {
    test('saves max 50 items with {updatedAt, items} schema under fixed key',
        () async {
      final artworks = List<ArtworkModel>.generate(60, _buildArtwork);
      final timestamp = DateTime.utc(2026, 12, 17, 8, 30, 0);

      final saved = await service.saveArtworks(artworks, updatedAt: timestamp);
      expect(saved, isTrue);

      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString('rupaka_explore_cache_v1');
      expect(rawJson, isNotNull);

      final decoded = jsonDecode(rawJson!) as Map<String, dynamic>;
      expect(decoded['updatedAt'], timestamp.toIso8601String());
      expect((decoded['items'] as List).length, 50);

      final loaded = await service.loadCachedArtworks();
      expect(loaded.length, 50);
      expect(loaded.first.id, 'art-0');
      expect(loaded.last.id, 'art-49');
      expect(loaded.first.previewSignedUrl,
          'https://example.com/signed/art-0.png');
      expect(await service.loadUpdatedAt(), timestamp);
    });

    test('returns empty list when cache is empty or corrupted', () async {
      expect(await service.loadCachedArtworks(), isEmpty);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('rupaka_explore_cache_v1', '{invalid-json');

      expect(await service.loadCachedArtworks(), isEmpty);
    });
  });
}

