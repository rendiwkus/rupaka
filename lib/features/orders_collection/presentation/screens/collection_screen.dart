import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/order_model.dart';
import '../../../auth_profile/presentation/providers/auth_provider.dart';
import '../providers/collection_provider.dart';
import '../providers/review_provider.dart';
import '../widgets/verified_review_section.dart';
import 'license_certificate_screen.dart';

typedef DownloadUrlLauncher = Future<bool> Function(Uri uri);

/// Layar Koleksi Saya pembeli (`orders.status = 'approved'`): akses unduh file asli
/// via RLS `artwork_assets` + Signed URL 60 detik, Sertifikat Offline, dan Verified Review (T23–T25).
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    this.buyerId,
    this.buyerDisplayName,
    this.showAppBar = false,
    this.onLaunchDownloadUrl,
  });

  final String? buyerId;
  final String? buyerDisplayName;
  final bool showAppBar;
  final DownloadUrlLauncher? onLaunchDownloadUrl;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final collection = context.read<CollectionProvider>();
      final reviews = context.read<ReviewProvider>();
      final buyerId = _resolveBuyerId();
      if (buyerId == null || buyerId.isEmpty) return;

      if (!collection.hasLoaded && !collection.isLoading) {
        collection.loadCollection(
          buyerId,
          fallbackBuyerName: _resolveBuyerName(),
        );
      }
      if (reviews.reviewedOrderIds.isEmpty) {
        reviews.loadReviewedOrders(buyerId);
      }
    });
  }

  String? _resolveBuyerId() {
    if (widget.buyerId != null) return widget.buyerId;
    try {
      return context.read<AuthProvider>().currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  String? _resolveBuyerName() {
    if (widget.buyerDisplayName != null &&
        widget.buyerDisplayName!.trim().isNotEmpty) {
      return widget.buyerDisplayName!.trim();
    }
    try {
      final user = context.read<AuthProvider>().currentUser;
      final metaName = user?.userMetadata?['full_name']?.toString().trim();
      if (metaName != null && metaName.isNotEmpty) return metaName;
      return user?.email;
    } catch (_) {
      return null;
    }
  }

  Future<void> _reload({bool showLoading = true}) async {
    final buyerId = _resolveBuyerId();
    if (buyerId == null || buyerId.isEmpty) return;
    final collection = context.read<CollectionProvider>();
    final reviews = context.read<ReviewProvider>();
    await Future.wait([
      collection.loadCollection(
        buyerId,
        fallbackBuyerName: _resolveBuyerName(),
        showLoading: showLoading,
      ),
      reviews.loadReviewedOrders(buyerId),
    ]);
  }

  void _openCertificate(OrderModel order, {required bool isOffline}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LicenseCertificateScreen.fromOrder(
          order,
          isOffline: isOffline,
          fallbackBuyerName: _resolveBuyerName(),
        ),
      ),
    );
  }

  Future<void> _handleDownload(OrderModel order) async {
    final provider = context.read<CollectionProvider>();
    final signedUrl = await provider.requestDownloadUrl(
      orderId: order.id,
      artworkId: order.artworkId,
    );
    if (!mounted) return;

    if (signedUrl == null || signedUrl.isEmpty) {
      showRupakaSnackBar(
        context,
        message:
            provider.actionErrorMessage ?? 'Gagal menyiapkan tautan unduhan.',
        type: RupakaSnackBarType.danger,
      );
      return;
    }

    final uri = Uri.tryParse(signedUrl);
    if (uri == null) {
      showRupakaSnackBar(
        context,
        message: 'Tautan unduhan tidak valid.',
        type: RupakaSnackBarType.danger,
      );
      return;
    }

    final launcher = widget.onLaunchDownloadUrl ?? _defaultLaunchUrl;
    final launched = await launcher(uri);
    if (!mounted) return;

    if (!launched) {
      showRupakaSnackBar(
        context,
        message: 'Tidak dapat membuka tautan unduhan di perangkat ini.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  static Future<bool> _defaultLaunchUrl(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _handleOpenReview(OrderModel order) async {
    final buyerId = _resolveBuyerId();
    if (buyerId == null || buyerId.isEmpty || order.artworkId.trim().isEmpty) {
      showRupakaSnackBar(
        context,
        message: 'Muat ulang koleksi saat online sebelum mengirim ulasan.',
        type: RupakaSnackBarType.warning,
      );
      return;
    }
    final reviewProvider = context.read<ReviewProvider>();
    await showVerifiedReviewSheet(
      context: context,
      reviewProvider: reviewProvider,
      artworkId: order.artworkId,
      artworkTitle: order.artworkTitle ?? 'Karya Digital',
      orderId: order.id,
      buyerId: buyerId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final collection = context.watch<CollectionProvider>();
    final reviews = context.watch<ReviewProvider>();

    final body = Column(
      children: [
        OfflineBanner(
          isOffline: collection.isOffline,
          onRetry: () => _reload(showLoading: false),
        ),
        Expanded(child: _buildContent(collection, reviews)),
      ],
    );

    if (!widget.showAppBar) {
      return ColoredBox(color: colors.background, child: body);
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Koleksi Saya')),
      body: body,
    );
  }

  Widget _buildContent(
    CollectionProvider collection,
    ReviewProvider reviews,
  ) {
    if (collection.isLoading && collection.items.isEmpty) {
      return const SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        child: OrderListSkeleton(itemCount: 4),
      );
    }

    if (collection.errorMessage != null && collection.items.isEmpty) {
      return RupakaErrorView(
        title: collection.isOffline
            ? 'Belum Ada Sertifikat Tersimpan'
            : 'Gagal Memuat Koleksi',
        message: collection.errorMessage!,
        onRetry: _reload,
      );
    }

    if (collection.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _reload(showLoading: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 64),
            RupakaEmptyState(
              icon: Icons.collections_bookmark_outlined,
              title: 'Belum Ada Koleksi',
              description:
                  'Karya gratis yang Anda klaim dan pesanan berbayar yang telah disetujui kreator akan tersimpan di sini.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _reload(showLoading: false),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: collection.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = collection.items[index];
          return _CollectionOrderCard(
            order: order,
            isOffline: collection.isOffline,
            isDownloading: collection.isDownloadingOrder(order.id),
            isAnyDownloading: collection.downloadingOrderId != null,
            isReviewed: reviews.isOrderReviewed(order.id),
            onOpenCertificate: () =>
                _openCertificate(order, isOffline: collection.isOffline),
            onDownload: () => _handleDownload(order),
            onWriteReview: () => _handleOpenReview(order),
          );
        },
      ),
    );
  }
}

class _CollectionOrderCard extends StatelessWidget {
  const _CollectionOrderCard({
    required this.order,
    required this.isOffline,
    required this.isDownloading,
    required this.isAnyDownloading,
    required this.isReviewed,
    required this.onOpenCertificate,
    required this.onDownload,
    required this.onWriteReview,
  });

  final OrderModel order;
  final bool isOffline;
  final bool isDownloading;
  final bool isAnyDownloading;
  final bool isReviewed;
  final VoidCallback onOpenCertificate;
  final VoidCallback onDownload;
  final VoidCallback onWriteReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final title = (order.artworkTitle?.trim().isNotEmpty ?? false)
        ? order.artworkTitle!.trim()
        : 'Karya Digital';
    final creator = (order.creatorName?.trim().isNotEmpty ?? false)
        ? order.creatorName!.trim()
        : 'Kreator Rupaka';
    final licenseCodeRaw = order.artworkLicenseType ??
        (order.amount == 0
            ? LicenseType.personal.value
            : LicenseType.commercial.value);
    final hasPreview = order.previewSignedUrl != null &&
        order.previewSignedUrl!.trim().isNotEmpty;
    final canDownload = !isOffline && order.artworkId.trim().isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: hasPreview
                      ? CachedNetworkImage(
                          imageUrl: order.previewSignedUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => const RupakaShimmer(
                            child: RupakaShimmerBox(
                              width: 68,
                              height: 68,
                              radius: 0,
                            ),
                          ),
                          errorWidget: (_, _, _) => ColoredBox(
                            color: colors.surfaceVariant,
                            child: Icon(
                              Icons.palette_outlined,
                              color: colors.textSecondary,
                            ),
                          ),
                        )
                      : ColoredBox(
                          color: colors.surfaceVariant,
                          child: Icon(
                            Icons.palette_outlined,
                            color: colors.textSecondary,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        LicenseBadge.fromCode(licenseCodeRaw),
                        if (order.artworkStatus == ArtworkStatus.archived.value)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceVariant,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusChip,
                              ),
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.archive_outlined,
                                  size: 13,
                                  color: colors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Diarsipkan',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: colors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'oleh $creator',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: colors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Kode Lisensi',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  order.licenseCode ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoStyle(
                    context,
                    fontSize: 13,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final certButton = RupakaButton(
                label: 'Lihat Sertifikat',
                icon: Icons.verified_outlined,
                variant: RupakaButtonVariant.outlined,
                onPressed: onOpenCertificate,
              );
              final downloadButton = RupakaButton(
                label: 'Unduh File Asli',
                icon: Icons.download_rounded,
                variant: RupakaButtonVariant.primary,
                isLoading: isDownloading,
                onPressed:
                    (canDownload && !isAnyDownloading) ? onDownload : null,
              );

              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    certButton,
                    const SizedBox(height: 8),
                    downloadButton,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: certButton),
                  const SizedBox(width: 10),
                  Expanded(child: downloadButton),
                ],
              );
            },
          ),
          if (order.isApproved) ...[
            const SizedBox(height: 10),
            if (isReviewed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: colors.success,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Sudah Diulas',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else if (isOffline)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Hubungkan internet untuk mengunduh file asli atau memberi ulasan.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              )
            else if (order.artworkId.trim().isNotEmpty)
              RupakaButton(
                label: 'Beri Ulasan',
                icon: Icons.rate_review_outlined,
                variant: RupakaButtonVariant.text,
                onPressed: onWriteReview,
              ),
          ],
        ],
      ),
    );
  }
}
