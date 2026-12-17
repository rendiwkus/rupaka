import 'package:flutter/foundation.dart';

import '../../../../models/artwork_model.dart';
import '../../data/explore_repository.dart';

/// 4 state utama tampilan galeri Explore sesuai standar UI Rupaka.
enum ExploreViewState { loading, empty, error, data }

/// State management galeri Explore (`Screen -> ExploreProvider -> ExploreRepository`).
class ExploreProvider extends ChangeNotifier {
  ExploreProvider({ExploreRepository? repository})
      : _repository = repository ?? const ExploreRepository();

  final ExploreRepository _repository;

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isDisposed = false;
  String? _errorMessage;
  List<ArtworkModel> _artworks = const [];
  List<ArtworkModel> _filteredArtworks = const [];

  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  List<ArtworkModel> get artworks => List<ArtworkModel>.unmodifiable(_artworks);
  List<ArtworkModel> get filteredArtworks =>
      List<ArtworkModel>.unmodifiable(_filteredArtworks);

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
      _filteredArtworks = fetched;
    } catch (error) {
      _errorMessage = _repository.mapErrorMessage(error);
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
