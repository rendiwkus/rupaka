import 'package:flutter_test/flutter_test.dart';

import 'package:project_uas_pemrograman_mobile/features/explore/data/explore_repository.dart';
import 'package:project_uas_pemrograman_mobile/features/explore/presentation/providers/explore_provider.dart';
import 'package:project_uas_pemrograman_mobile/models/artwork_model.dart';

class _FakeExploreRepository extends ExploreRepository {
  _FakeExploreRepository({this.artworks = const [], this.error});

  List<ArtworkModel> artworks;
  Object? error;

  @override
  Future<List<ArtworkModel>> fetchArtworks() async {
    if (error != null) throw error!;
    return artworks;
  }
}

ArtworkModel _sampleArtwork(String id) {
  return ArtworkModel(
    id: id,
    creatorId: 'creator-1',
    title: 'Karya $id',
    description: 'Deskripsi karya $id',
    category: 'ilustrasi',
    licenseType: 'personal',
    price: 0,
    previewUrl: 'previews/$id/cover.png',
    previewSignedUrl: 'https://example.com/signed/$id.png',
    creatorName: 'Brilianta',
    creatorCity: 'Singaraja',
  );
}

void main() {
  group('ExploreProvider (T06)', () {
    test('handles loading -> data state transition cleanly', () async {
      final repo = _FakeExploreRepository(artworks: [_sampleArtwork('a-1')]);
      final provider = ExploreProvider(repository: repo);
      final observedStates = <ExploreViewState>[];

      provider.addListener(() {
        observedStates.add(provider.viewState);
      });

      await provider.loadArtworks();

      expect(observedStates, [ExploreViewState.loading, ExploreViewState.data]);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.artworks.length, 1);
      expect(provider.filteredArtworks.length, 1);
    });

    test('handles empty state when repository returns no artworks', () async {
      final repo = _FakeExploreRepository(artworks: const []);
      final provider = ExploreProvider(repository: repo);

      await provider.loadArtworks();

      expect(provider.viewState, ExploreViewState.empty);
      expect(provider.isEmpty, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test('handles error state with Indonesian message when fetch fails',
        () async {
      final repo = _FakeExploreRepository(
        error: Exception('SocketException: Failed host lookup'),
      );
      final provider = ExploreProvider(repository: repo);

      await provider.loadArtworks();

      expect(provider.viewState, ExploreViewState.error);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, contains('internet'));
    });

    test('keeps existing data visible during pull-to-refresh failure',
        () async {
      final repo = _FakeExploreRepository(artworks: [_sampleArtwork('a-1')]);
      final provider = ExploreProvider(repository: repo);

      await provider.loadArtworks();
      expect(provider.viewState, ExploreViewState.data);

      repo.error = Exception('SocketException: offline');
      await provider.loadArtworks(refresh: true);

      expect(provider.isRefreshing, isFalse);
      expect(provider.viewState, ExploreViewState.data);
      expect(provider.artworks.length, 1);
      expect(provider.errorMessage, isNotNull);
    });
  });

  group('ExploreProvider Search & Filter (T08)', () {
    final sampleItems = [
      const ArtworkModel(
        id: '1',
        creatorId: 'c-1',
        title: 'Ilustrasi Barong Bali',
        description: 'Vektor warna tradisional',
        category: 'ilustrasi',
        licenseType: 'personal',
        price: 0,
        previewUrl: '',
      ),
      const ArtworkModel(
        id: '2',
        creatorId: 'c-2',
        title: 'Template Pitch Deck',
        description: 'Presentasi startup modern',
        category: 'template',
        licenseType: 'commercial',
        price: 45000,
        previewUrl: '',
      ),
      const ArtworkModel(
        id: '3',
        creatorId: 'c-3',
        title: 'Foto Pantai Lovina',
        description: 'Sunrise eksklusif Bali Utara',
        category: 'fotografi',
        licenseType: 'exclusive',
        price: 250000,
        previewUrl: '',
      ),
    ];

    test('filters by search query with 350ms debounce (title & description)',
        () async {
      final provider = ExploreProvider(
        repository: _FakeExploreRepository(artworks: sampleItems),
      );
      await provider.loadArtworks();

      provider.setSearchQuery(
        'bali',
        debounce: const Duration(milliseconds: 50),
      );
      // Belum berubah sebelum debounce selesai
      expect(provider.filteredArtworks.length, 3);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(provider.filteredArtworks.map((e) => e.id).toList(), ['1', '3']);

      provider.dispose();
    });

    test('combines category, price, and license filters and resets cleanly',
        () async {
      final provider = ExploreProvider(
        repository: _FakeExploreRepository(artworks: sampleItems),
      );
      await provider.loadArtworks();

      provider.setPriceFilter(ExplorePriceFilter.paid);
      expect(provider.filteredArtworks.map((e) => e.id).toList(), ['2', '3']);

      provider.setLicense('exclusive');
      expect(provider.filteredArtworks.map((e) => e.id).toList(), ['3']);

      provider.setCategory('ilustrasi');
      expect(provider.filteredArtworks, isEmpty);
      expect(provider.viewState, ExploreViewState.empty);
      expect(provider.hasActiveFilters, isTrue);

      provider.resetFilters();
      expect(provider.hasActiveFilters, isFalse);
      expect(provider.filteredArtworks.length, 3);
      expect(provider.viewState, ExploreViewState.data);

      provider.dispose();
    });
  });
}

