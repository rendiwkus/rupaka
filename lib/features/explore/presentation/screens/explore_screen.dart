import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../providers/explore_provider.dart';
import '../widgets/artwork_card.dart';

/// Layar utama Galeri Explore (`Screen -> ExploreProvider -> ExploreRepository`).
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({
    super.key,
    this.provider,
    this.autoLoad = true,
  });

  /// Opsional untuk injeksi [ExploreProvider] (misal saat testing atau integrasi eksternal).
  final ExploreProvider? provider;
  final bool autoLoad;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<ExploreProvider>.value(
        value: provider!,
        child: _ExploreView(autoLoad: autoLoad),
      );
    }

    // Gunakan ExploreProvider dari ancestor jika sudah terdaftar di MultiProvider.
    final existing = Provider.of<ExploreProvider?>(context, listen: false);
    if (existing != null) {
      return _ExploreView(autoLoad: autoLoad);
    }

    return ChangeNotifierProvider<ExploreProvider>(
      create: (_) => ExploreProvider(),
      child: _ExploreView(autoLoad: autoLoad),
    );
  }
}

class _ExploreView extends StatefulWidget {
  const _ExploreView({required this.autoLoad});

  final bool autoLoad;

  @override
  State<_ExploreView> createState() => _ExploreViewState();
}

class _ExploreViewState extends State<_ExploreView> {
  @override
  void initState() {
    super.initState();
    if (widget.autoLoad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final provider = context.read<ExploreProvider>();
        if (provider.artworks.isEmpty && !provider.isLoading) {
          provider.loadArtworks();
        }
      });
    }
  }

  Future<void> _handleRefresh(ExploreProvider provider) async {
    await provider.loadArtworks(refresh: true);
    if (!mounted) return;

    if (provider.hasError && provider.artworks.isNotEmpty) {
      showRupakaSnackBar(
        context,
        message: provider.errorMessage!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = context.rupakaColors;
    final provider = context.watch<ExploreProvider>();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Explore'),
      ),
      body: Column(
        children: [
          // Slot OfflineBanner siap disambungkan ke status offline di T10.
          OfflineBanner(
            isOffline: false,
            onRetry: () => provider.loadArtworks(refresh: true),
          ),
          Expanded(
            child: _buildBody(context, provider, colorScheme),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ExploreProvider provider,
    ColorScheme colorScheme,
  ) {
    switch (provider.viewState) {
      case ExploreViewState.loading:
        return const SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: ExploreGridSkeleton(),
        );
      case ExploreViewState.error:
        return RefreshIndicator(
          color: colorScheme.primary,
          backgroundColor: colorScheme.surface,
          onRefresh: () => provider.loadArtworks(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: RupakaErrorView(
                    message: provider.errorMessage ??
                        'Gagal memuat katalog karya. Silakan coba lagi.',
                    onRetry: () => provider.loadArtworks(),
                  ),
                ),
              );
            },
          ),
        );
      case ExploreViewState.empty:
        return RefreshIndicator(
          color: colorScheme.primary,
          backgroundColor: colorScheme.surface,
          onRefresh: () => provider.loadArtworks(refresh: true),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: RupakaEmptyState(
                    icon: Icons.explore_outlined,
                    title: 'Belum Ada Karya',
                    description:
                        'Katalog karya digital masih kosong. Tarik ke bawah untuk menyegarkan.',
                    actionLabel: 'Muat Ulang',
                    onAction: () => provider.loadArtworks(refresh: true),
                  ),
                ),
              );
            },
          ),
        );
      case ExploreViewState.data:
        final items = provider.filteredArtworks;
        return RefreshIndicator(
          color: colorScheme.primary,
          backgroundColor: colorScheme.surface,
          onRefresh: () => _handleRefresh(provider),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
              return GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.64,
                ),
                itemBuilder: (context, index) {
                  final artwork = items[index];
                  return ArtworkCard(
                    artwork: artwork,
                    index: index,
                    onTap: () => AppRouter.openArtworkDetail(
                      context,
                      artwork.id,
                    ),
                  );
                },
              );
            },
          ),
        );
    }
  }
}

