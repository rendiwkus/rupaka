import 'package:material_ui/material_ui.dart';

import '../../data/welcome_showcase_repository.dart';

/// Provider Living Gallery Marquee di `WelcomeScreen` (Task U02).
/// Menggabungkan karya terbaru dari Supabase (atau cache lokal) dengan kurasi
/// fallback agar 2 baris marquee selalu terisi penuh, cepat, dan aman saat offline.
class WelcomeShowcaseProvider extends ChangeNotifier {
  WelcomeShowcaseProvider({WelcomeShowcaseRepository? repository})
      : _repository = repository ?? const WelcomeShowcaseRepository();

  final WelcomeShowcaseRepository _repository;

  List<WelcomeShowcaseItem> _items = WelcomeShowcaseRepository.curatedFallbacks;
  bool _isRefreshing = false;
  bool _hasLiveArtworks = false;
  bool _disposed = false;

  List<WelcomeShowcaseItem> get items => List.unmodifiable(_items);
  List<WelcomeShowcaseItem> get topRowItems =>
      _items.take(4).toList(growable: false);
  List<WelcomeShowcaseItem> get bottomRowItems =>
      _items.skip(4).take(4).toList(growable: false);

  bool get isRefreshing => _isRefreshing;
  bool get hasLiveArtworks => _hasLiveArtworks;

  /// Memuat cache showcase lokal secara instan, lalu menyegarkan dari Supabase.
  Future<void> loadShowcase() async {
    if (_isRefreshing) return;
    _isRefreshing = true;

    try {
      final cached = await _repository.loadCachedShowcase();
      if (_disposed) return;
      if (cached.isNotEmpty) {
        _items = _mergeWithCuratedFallbacks(cached);
        _hasLiveArtworks = true;
        _safeNotify();
      }

      final latest = await _repository.fetchLatestShowcase(
        limit: WelcomeShowcaseRepository.maxShowcaseItems,
      );
      if (_disposed) return;
      if (latest.isNotEmpty) {
        _items = _mergeWithCuratedFallbacks(latest);
        _hasLiveArtworks = true;
        _safeNotify();
        await _repository.saveCachedShowcase(latest);
      }
    } catch (_) {
      // Tetap tampilkan cache / kurasi fallback lokal tanpa crash saat offline.
    } finally {
      _isRefreshing = false;
      _safeNotify();
    }
  }

  List<WelcomeShowcaseItem> _mergeWithCuratedFallbacks(
    List<WelcomeShowcaseItem> primary,
  ) {
    final result = <WelcomeShowcaseItem>[];
    final seenTitles = <String>{};

    for (final item in primary) {
      if (result.length >= WelcomeShowcaseRepository.maxShowcaseItems) break;
      final key = item.title.trim().toLowerCase();
      if (key.isEmpty || seenTitles.contains(key)) continue;
      seenTitles.add(key);
      result.add(item);
    }

    for (final fallback in WelcomeShowcaseRepository.curatedFallbacks) {
      if (result.length >= WelcomeShowcaseRepository.maxShowcaseItems) break;
      final key = fallback.title.trim().toLowerCase();
      if (seenTitles.contains(key)) continue;
      seenTitles.add(key);
      result.add(fallback);
    }

    return result;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
