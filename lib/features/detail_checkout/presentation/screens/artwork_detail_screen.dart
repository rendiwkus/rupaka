import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/artwork_model.dart';
import '../../../../models/order_model.dart';
import '../../data/detail_checkout_repository.dart';
import '../providers/artwork_detail_provider.dart';
import '../widgets/claim_success_sheet.dart';
import '../widgets/license_summary_card.dart';
import '../widgets/verified_reviews_section.dart';
import '../widgets/watermark_preview.dart';
import 'checkout_qris_screen.dart';

/// Layar Detail Karya (T16, T17, T18, T20):
/// Pratinjau Hero + WatermarkOverlay diagonal, Lightbox zoom, Ringkasan Lisensi,
/// Verified Reviews, Sticky CTA Bar, dan Modal Sukses Klaim Gratis + Traktir QRIS.
class ArtworkDetailScreen extends StatelessWidget {
  const ArtworkDetailScreen({
    super.key,
    required this.artworkId,
    this.repository,
    this.provider,
  });

  final String artworkId;
  final DetailCheckoutRepository? repository;
  final ArtworkDetailProvider? provider;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<ArtworkDetailProvider>.value(
        value: provider!,
        child: _ArtworkDetailView(
          artworkId: artworkId,
          repository: repository,
        ),
      );
    }

    return ChangeNotifierProvider<ArtworkDetailProvider>(
      create: (_) => ArtworkDetailProvider(repository: repository)
        ..loadDetail(artworkId),
      child: _ArtworkDetailView(
        artworkId: artworkId,
        repository: repository,
      ),
    );
  }
}

class _ArtworkDetailView extends StatelessWidget {
  const _ArtworkDetailView({
    required this.artworkId,
    this.repository,
  });

  final String artworkId;
  final DetailCheckoutRepository? repository;

  Future<void> _handleClaimFree(
    BuildContext context,
    ArtworkDetailProvider detailProvider,
  ) async {
    final order = await detailProvider.claimFreeArtwork();
    if (!context.mounted) return;

    if (order == null) {
      showRupakaSnackBar(
        context,
        message: detailProvider.claimErrorMessage ??
            'Gagal mengklaim karya gratis.',
        type: RupakaSnackBarType.danger,
      );
      return;
    }

    final artwork = detailProvider.artwork!;
    await showRupakaSheet<void>(
      context: context,
      title: 'Klaim Karya Berhasil',
      builder: (_) => ClaimSuccessSheet(
        artwork: artwork,
        order: order,
        hasCreatorQris: detailProvider.hasCreatorQris,
        creatorQrisSignedUrl: detailProvider.creatorQrisSignedUrl,
        recommendations: detailProvider.paidRecommendations,
        onOpenCollection: () => _openCollectionTab(context),
        onSelectRecommendation: (item) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ArtworkDetailScreen(
                artworkId: item.id,
                repository: repository,
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCheckout(
    BuildContext context,
    ArtworkDetailProvider detailProvider,
  ) async {
    final artwork = detailProvider.artwork;
    if (artwork == null) return;

    final order = await Navigator.of(context).push<OrderModel>(
      MaterialPageRoute<OrderModel>(
        builder: (_) => CheckoutQrisScreen(
          artwork: artwork,
          qrisSignedUrl: detailProvider.creatorQrisSignedUrl,
          repository: repository,
        ),
      ),
    );

    if (order != null && context.mounted) {
      detailProvider.markPendingOrder(order);
    }
  }

  void _openCollectionTab(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final detailProvider = context.watch<ArtworkDetailProvider>();
    final artwork = detailProvider.artwork;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Detail Karya')),
      body: Builder(
        builder: (context) {
          if (detailProvider.isLoading && artwork == null) {
            return const DetailSkeleton();
          }
          if (detailProvider.errorMessage != null && artwork == null) {
            return RupakaErrorView(
              message: detailProvider.errorMessage!,
              onRetry: () => detailProvider.loadDetail(artworkId),
            );
          }
          if (artwork == null) {
            return RupakaEmptyState(
              icon: Icons.palette_outlined,
              title: 'Karya tidak ditemukan',
              description: 'Karya ini mungkin telah dihapus atau diarsipkan.',
              actionLabel: 'Muat Ulang',
              onAction: () => detailProvider.loadDetail(artworkId),
            );
          }

          return RefreshIndicator(
            color: colors.primary,
            onRefresh: () => detailProvider.loadDetail(artworkId),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                WatermarkPreview(
                  artworkId: artwork.id,
                  title: artwork.title,
                  imageUrl: artwork.previewSignedUrl,
                  showWatermark: detailProvider.shouldShowWatermark,
                  isSoldOut: artwork.isSoldOut,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceVariant,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusChip,
                        ),
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        artwork.categoryEnum.label,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textPrimary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    LicenseBadge(
                      licenseType: artwork.licenseEnum,
                      compact: false,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(artwork.title, style: textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  RupakaFormatters.formatRupiah(
                    artwork.price,
                    zeroAsFree: true,
                  ),
                  style: AppTheme.monoStyle(
                    context,
                    fontSize: 20,
                    color: artwork.isFree ? colors.success : colors.primary,
                  ),
                ),
                if (detailProvider.userOrder != null) ...[
                  const SizedBox(height: 14),
                  _OrderStatusBanner(order: detailProvider.userOrder!),
                ],
                const SizedBox(height: 16),
                _CreatorInfoCard(
                  artwork: artwork,
                  avatarSignedUrl: detailProvider.creatorAvatarSignedUrl,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Deskripsi Karya', style: textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(
                        artwork.description,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LicenseSummaryCard(licenseType: artwork.licenseEnum),
                const SizedBox(height: 16),
                VerifiedReviewsSection(reviews: detailProvider.reviews),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: artwork == null
          ? null
          : _DetailBottomBar(
              artwork: artwork,
              provider: detailProvider,
              onClaimFree: () => _handleClaimFree(context, detailProvider),
              onCheckout: () => _openCheckout(context, detailProvider),
              onOpenCollection: () => _openCollectionTab(context),
            ),
    );
  }
}

class _CreatorInfoCard extends StatelessWidget {
  const _CreatorInfoCard({
    required this.artwork,
    this.avatarSignedUrl,
  });

  final ArtworkModel artwork;
  final String? avatarSignedUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final creatorName = (artwork.creatorName != null &&
            artwork.creatorName!.trim().isNotEmpty)
        ? artwork.creatorName!.trim()
        : 'Kreator Rupaka';
    final username = artwork.creatorUsername?.trim();
    final city = (artwork.city != null && artwork.city!.trim().isNotEmpty)
        ? artwork.city!.trim()
        : artwork.creatorCity?.trim();
    final hasAvatar =
        avatarSignedUrl != null && avatarSignedUrl!.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Container(
              width: 44,
              height: 44,
              color: colors.surfaceVariant,
              alignment: Alignment.center,
              child: hasAvatar
                  ? CachedNetworkImage(
                      imageUrl: avatarSignedUrl!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => Icon(
                        Icons.person_outline_rounded,
                        color: colors.textSecondary,
                      ),
                    )
                  : Icon(
                      Icons.person_outline_rounded,
                      color: colors.textSecondary,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  creatorName,
                  style: textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (username != null && username.isNotEmpty)
                      Flexible(
                        child: Text(
                          '@$username',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (username != null &&
                        username.isNotEmpty &&
                        city != null &&
                        city.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '•',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    if (city != null && city.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            city,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderStatusBanner extends StatelessWidget {
  const _OrderStatusBanner({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final (Color accent, IconData icon, String title, String detail) =
        switch (order.status) {
      'approved' => (
          colors.success,
          Icons.verified_rounded,
          'Karya Sudah Anda Miliki',
          order.licenseCode != null
              ? 'Kode Lisensi: ${order.licenseCode}'
              : 'Akses file asli tersedia di Koleksi Saya.',
        ),
      'pending' => (
          colors.warning,
          Icons.hourglass_top_rounded,
          'Menunggu Verifikasi Kreator',
          'Bukti transfer Anda sedang diperiksa oleh kreator.',
        ),
      _ => (
          colors.danger,
          Icons.cancel_outlined,
          'Pesanan Sebelumnya Ditolak',
          (order.rejectionReason != null &&
                  order.rejectionReason!.trim().isNotEmpty)
              ? 'Alasan: ${order.rejectionReason!.trim()}'
              : 'Silakan kirim ulang bukti pembayaran yang valid.',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(color: accent),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBottomBar extends StatelessWidget {
  const _DetailBottomBar({
    required this.artwork,
    required this.provider,
    required this.onClaimFree,
    required this.onCheckout,
    required this.onOpenCollection,
  });

  final ArtworkModel artwork;
  final ArtworkDetailProvider provider;
  final VoidCallback onClaimFree;
  final VoidCallback onCheckout;
  final VoidCallback onOpenCollection;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    late final Widget ctaButton;
    if (provider.isOwner) {
      ctaButton = const RupakaButton(
        label: 'Ini karya Anda',
        icon: Icons.person_pin_outlined,
        variant: RupakaButtonVariant.secondary,
        onPressed: null,
      );
    } else if (provider.hasApprovedOrder) {
      ctaButton = RupakaButton(
        label: 'Sudah Dimiliki — Buka Koleksi',
        icon: Icons.collections_bookmark_outlined,
        onPressed: onOpenCollection,
      );
    } else if (provider.hasPendingOrder) {
      ctaButton = const RupakaButton(
        label: 'Menunggu Verifikasi Kreator',
        icon: Icons.hourglass_top_rounded,
        variant: RupakaButtonVariant.secondary,
        onPressed: null,
      );
    } else if (artwork.isSoldOut) {
      ctaButton = const RupakaButton(
        label: 'Sold Out',
        icon: Icons.block_rounded,
        variant: RupakaButtonVariant.secondary,
        onPressed: null,
      );
    } else if (artwork.isArchived) {
      ctaButton = const RupakaButton(
        label: 'Karya Diarsipkan',
        icon: Icons.archive_outlined,
        variant: RupakaButtonVariant.secondary,
        onPressed: null,
      );
    } else if (artwork.isFree) {
      ctaButton = RupakaButton(
        label: 'Klaim Gratis (Rp 0)',
        icon: Icons.verified_outlined,
        isLoading: provider.isClaiming,
        onPressed: onClaimFree,
      );
    } else {
      ctaButton = RupakaButton(
        label: 'Beli Lisensi via QRIS',
        icon: Icons.qr_code_2_rounded,
        onPressed: onCheckout,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: ctaButton,
        ),
      ),
    );
  }
}
