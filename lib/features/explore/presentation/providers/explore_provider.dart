import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/services/location_service.dart';
import '../../../../models/artwork_model.dart';
import '../../data/explore_cache_service.dart';
import '../../data/explore_repository.dart';

/// 4 state utama tampilan galeri Explore sesuai standar UI Rupaka.
enum ExploreViewState { loading, empty, error, data }

/// Filter rentang harga di galeri Explore (Semua / Gratis / Berbayar).
enum ExplorePriceFilter {
  all('Semua Harga'),
  free('Gratis'),
  paid('Berbayar');

  const ExplorePriceFilter(this.label);

  final String label;
}

/// Hasil toggle filter GPS "Kreator Terdekat" agar UI bisa menampilkan pesan/tautan pengaturan.
class NearbyFilterResult {
  const NearbyFilterResult({
    required this.isEnabled,
    this.errorMessage,
    this.isPermanentlyDenied = false,
    this.isServiceDisabled = false,
  });

  final bool isEnabled;
  final String? errorMessage;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;
}

/// State management galeri Explore (`Screen -> ExploreProvider -> ExploreRepository`).
class ExploreProvider extends ChangeNotifier {
  ExploreProvider({
    ExploreRepository? repository,
    LocationService? locationService,
    ExploreCacheService? cacheService,
  })  : _repository = repository ?? const ExploreRepository(),
        _locationService = locationService ?? const LocationService(),
        _cacheService = cacheService ?? const ExploreCacheService();

  static const Duration defaultSearchDebounce = Duration(milliseconds: 350);

  final ExploreRepository _repository;
  final LocationService _locationService;
  final ExploreCacheService _cacheService;

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isLocating = false;
  bool _isNearbyEnabled = false;
  bool _isOffline = false;
  bool _isDisposed = false;
  String? _errorMessage;
  List<ArtworkModel> _artworks = const [];
  List<ArtworkModel> _filteredArtworks = const [];

  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedLicense;
  ExplorePriceFilter _selectedPriceFilter = ExplorePriceFilter.all;
  double? _userLatitude;
  double? _userLongitude;
  Timer? _searchDebounce;

  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  bool get isLocating => _isLocating;
  bool get isNearbyEnabled => _isNearbyEnabled;
  bool get isOffline => _isOffline;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  List<ArtworkModel> get artworks => List<ArtworkModel>.unmodifiable(_artworks);
  List<ArtworkModel> get filteredArtworks =>
      List<ArtworkModel>.unmodifiable(_filteredArtworks);

  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;
  String? get selectedLicense => _selectedLicense;
  ExplorePriceFilter get selectedPriceFilter => _selectedPriceFilter;

  bool get hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedCategory != null ||
      _selectedLicense != null ||
      _selectedPriceFilter != ExplorePriceFilter.all ||
      _isNearbyEnabled;

  /// Menentukan state UI aktif: `loading`, `error`, `empty`, atau `data`.
  ExploreViewState get viewState {
    if (_isLoading && _artworks.isEmpty) {
      return ExploreViewState.loading;
    }
    if (_errorMessage != null && _artworks.isEmpty) {
      return ExploreViewState.error;
    }
    if (_filteredArtworks.isEmpty) {
      return ExploreViewState.empty;
    }
    return ExploreViewState.data;
  }

  bool get isEmpty => viewState == ExploreViewState.empty;
  bool get hasData => viewState == ExploreViewState.data;

  /// Memuat katalog karya dari [ExploreRepository].
  /// Gunakan `refresh: true` untuk pull-to-refresh tanpa mengosongkan daftar yang sudah tampil.
  Future<void> loadArtworks({bool refresh = false}) async {
    if (_isLoading || _isRefreshing) return;

    if (refresh) {
      _isRefreshing = true;
    } else {
      _isLoading = true;
    }
    _errorMessage = null;
    _safeNotify();

    try {
      final fetched = await _repository.fetchArtworks();
      _artworks = fetched;
      _isOffline = false;
      _applyFilters();
      await _cacheService.saveArtworks(fetched);
    } catch (error) {
      final mappedError = _repository.mapErrorMessage(error);
      if (_repository.isNetworkError(error)) {
        final cached = await _cacheService.loadCachedArtworks();
        if (cached.isNotEmpty) {
          _artworks = cached;
          _isOffline = true;
          _errorMessage = null;
          _applyFilters();
        } else {
          _isOffline = _artworks.isNotEmpty;
          _errorMessage = mappedError;
        }
      } else {
        _errorMessage = mappedError;
      }
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      _safeNotify();
    }
  }

  /// Mengubah kata kunci pencarian dengan debounce 350ms (atau langsung jika `immediate: true`).
  void setSearchQuery(
    String query, {
    bool immediate = false,
    Duration debounce = defaultSearchDebounce,
  }) {
    _searchDebounce?.cancel();
    final normalized = query.trim();

    if (immediate || debounce <= Duration.zero) {
      if (_searchQuery == normalized) return;
      _searchQuery = normalized;
      _applyFilters();
      _safeNotify();
      return;
    }

    _searchDebounce = Timer(debounce, () {
      if (_isDisposed || _searchQuery == normalized) return;
      _searchQuery = normalized;
      _applyFilters();
      _safeNotify();
    });
  }

  /// Memilih filter kategori (`null` untuk Semua).
  void setCategory(String? category) {
    final normalized =
        (category == null || category.trim().isEmpty) ? null : category.trim();
    if (_selectedCategory == normalized) return;
    _selectedCategory = normalized;
    _applyFilters();
    _safeNotify();
  }

  /// Memilih filter jenis lisensi (`null` untuk Semua).
  void setLicense(String? license) {
    final normalized =
        (license == null || license.trim().isEmpty) ? null : license.trim();
    if (_selectedLicense == normalized) return;
    _selectedLicense = normalized;
    _applyFilters();
    _safeNotify();
  }

  /// Memilih filter harga (`Semua Harga` / `Gratis` / `Berbayar`).
  void setPriceFilter(ExplorePriceFilter filter) {
    if (_selectedPriceFilter == filter) return;
    _selectedPriceFilter = filter;
    _applyFilters();
    _safeNotify();
  }

  /// Mengaktifkan atau menonaktifkan pengurutan "Kreator Terdekat" berbasis GPS (Haversine).
  Future<NearbyFilterResult> toggleNearbyFilter() async {
    if (_isLocating) {
      return NearbyFilterResult(isEnabled: _isNearbyEnabled);
    }

    if (_isNearbyEnabled) {
      _isNearbyEnabled = false;
      _applyFilters();
      _safeNotify();
      return const NearbyFilterResult(isEnabled: false);
    }

    _isLocating = true;
    _safeNotify();

    try {
      final position = await _locationService.getCurrentPosition();
      _userLatitude = position.latitude;
      _userLongitude = position.longitude;
      _isNearbyEnabled = true;
      _applyFilters();
      return const NearbyFilterResult(isEnabled: true);
    } on LocationException catch (e) {
      _isNearbyEnabled = false;
      return NearbyFilterResult(
        isEnabled: false,
        errorMessage: e.message,
        isPermanentlyDenied: e.isPermanentlyDenied,
        isServiceDisabled: e.isServiceDisabled,
      );
    } catch (_) {
      _isNearbyEnabled = false;
      return const NearbyFilterResult(
        isEnabled: false,
        errorMessage:
            'Gagal mengambil lokasi perangkat. Pastikan GPS aktif lalu coba lagi.',
      );
    } finally {
      _isLocating = false;
      _safeNotify();
    }
  }

  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  /// Mengembalikan seluruh filter, pencarian, dan mode terdekat ke kondisi awal.
  void resetFilters() {
    _searchDebounce?.cancel();
    if (!hasActiveFilters) return;
    _searchQuery = '';
    _selectedCategory = null;
    _selectedLicense = null;
    _selectedPriceFilter = ExplorePriceFilter.all;
    _isNearbyEnabled = false;
    _applyFilters();
    _safeNotify();
  }

  void _applyFilters() {
    final queryLower = _searchQuery.toLowerCase();

    final matched = _artworks.where((artwork) {
      if (queryLower.isNotEmpty) {
        final matchesTitle = artwork.title.toLowerCase().contains(queryLower);
        final matchesDesc =
            artwork.description.toLowerCase().contains(queryLower);
        if (!matchesTitle && !matchesDesc) return false;
      }

      if (_selectedCategory != null && artwork.category != _selectedCategory) {
        return false;
      }

      if (_selectedLicense != null && artwork.licenseType != _selectedLicense) {
        return false;
      }

      switch (_selectedPriceFilter) {
        case ExplorePriceFilter.all:
          break;
        case ExplorePriceFilter.free:
          if (!artwork.isFree) return false;
        case ExplorePriceFilter.paid:
          if (artwork.isFree) return false;
      }

      return true;
    });

    if (_isNearbyEnabled &&
        _userLatitude != null &&
        _userLongitude != null) {
      final withCoords = <ArtworkModel>[];
      final withoutCoords = <ArtworkModel>[];

      for (final artwork in matched) {
        if (artwork.hasCoordinates) {
          final distanceKm = _locationService.calculateDistanceKm(
            _userLatitude!,
            _userLongitude!,
            artwork.latitude!,
            artwork.longitude!,
          );
          withCoords.add(artwork.copyWith(distanceKm: distanceKm));
        } else {
          withoutCoords.add(artwork);
        }
      }

      withCoords.sort(
        (a, b) => (a.distanceKm ?? double.infinity)
            .compareTo(b.distanceKm ?? double.infinity),
      );
      _filteredArtworks = [...withCoords, ...withoutCoords];
      return;
    }

    _filteredArtworks = matched.toList();
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _isDisposed = true;
    super.dispose();
  }
}
