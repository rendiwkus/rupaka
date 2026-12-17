import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/watermark_overlay.dart';
import '../../../../models/artwork_model.dart';
import '../../../../models/order_model.dart';
import 'traktir_qris_sheet.dart';

/// Konten Modal Bottom Sheet sukses klaim karya gratis (T18):
/// - Kode Lisensi `RPK-YYYY-XXXXXX` (JetBrains Mono) + tombol Salin beranimasi
/// - Tombol sukarela "Traktir Kreator (QRIS)" jika kreator punya QRIS
/// - Carousel horizontal rekomendasi maksimal 4 karya berbayar kreator
class ClaimSuccessSheet extends StatefulWidget {
  const ClaimSuccessSheet({
    super.key,
    required this.artwork,
    required this.order,
    required this.hasCreatorQris,
    required this.creatorQrisSignedUrl,
    required this.recommendations,
    required this.onOpenCollection,
    required this.onSelectRecommendation,
  });

  final ArtworkModel artwork;
  final OrderModel order;
  final bool hasCreatorQris;
  final String? creatorQrisSignedUrl;
  final List<ArtworkModel> recommendations;
  final VoidCallback onOpenCollection;
  final ValueChanged<ArtworkModel> onSelectRecommendation;

  @override
  State<ClaimSuccessSheet> createState() => _ClaimSuccessSheetState();
}

class _ClaimSuccessSheetState extends State<ClaimSuccessSheet> {
  bool _copied = false;

  Future<void> _copyLicenseCode() async {
    final code = widget.order.licenseCode ?? '';
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    setState(() => _copied = true);
    showRupakaSnackBar(
      context,
      message: 'Kode lisensi disalin ke papan klip.',
      type: RupakaSnackBarType.success,
    );
  }

  void _openTraktirSheet() {
    final qrisUrl = widget.creatorQrisSignedUrl;
    if (qrisUrl == null || qrisUrl.trim().isEmpty) return;

    final creatorLabel = widget.artwork.creatorName ??
        (widget.artwork.creatorUsername != null
            ? '@${widget.artwork.creatorUsername}'
            : 'Kreator Rupaka');

    showRupakaSheet<void>(
      context: context,
      title: 'Traktir Kreator (QRIS)',
      builder: (_) => TraktirQrisSheet(
        creatorName: creatorLabel,
        qrisImageUrl: qrisUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final licenseCode = widget.order.licenseCode ?? '-';
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.success.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.verified_rounded,
                  color: colors.success,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lisensi Personal Aktif',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.artwork.title,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.surfaceVariant.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(AppTheme.radiusCard),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kode Lisensi',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        licenseCode,
                        style: AppTheme.monoStyle(
                          context,
                          fontSize: 17,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppTheme.minTouchTarget,
                    minHeight: AppTheme.minTouchTarget,
                  ),
                  child: OutlinedButton.icon(
                    onPressed: _copyLicenseCode,
                    icon: Icon(
                      _copied ? Icons.check_rounded : Icons.copy_rounded,
                      size: 16,
                      color: _copied ? colors.success : colors.primary,
                    ),
                    label: AnimatedSwitcher(
                      duration: disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: Text(
                        _copied ? 'Disalin' : 'Salin',
                        key: ValueKey<bool>(_copied),
                        style: textTheme.labelMedium?.copyWith(
                          color: _copied ? colors.success : colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RupakaButton(
            label: 'Buka Koleksi Saya',
            icon: Icons.collections_bookmark_outlined,
            onPressed: () {
              Navigator.of(context).pop();
              widget.onOpenCollection();
            },
          ),
          if (widget.hasCreatorQris) ...[
            const SizedBox(height: 10),
            RupakaButton(
              label: 'Traktir Kreator (QRIS)',
              icon: Icons.qr_code_2_rounded,
              variant: RupakaButtonVariant.secondary,
              onPressed: _openTraktirSheet,
            ),
          ],
          if (widget.recommendations.isNotEmpty) ...[
            const SizedBox(height: 20),
            Divider(color: colors.border),
            const SizedBox(height: 14),
            Text(
              'Karya Berbayar Kreator Ini',
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 188,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.recommendations.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = widget.recommendations[index];
                  return _RecommendationCard(
                    artwork: item,
                    onTap: () {
                      Navigator.of(context).pop();
                      widget.onSelectRecommendation(item);
                    },
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.artwork,
    required this.onTap,
  });

  final ArtworkModel artwork;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final preview = artwork.previewSignedUrl;

    return SizedBox(
      width: 152,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: WatermarkOverlay(
                  enabled: true,
                  child: (preview != null && preview.trim().isNotEmpty)
                      ? CachedNetworkImage(
                          imageUrl: preview,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => const RupakaShimmer(
                            child: RupakaShimmerBox(height: 90, radius: 0),
                          ),
                          errorWidget: (_, _, _) => Container(
                            color: colors.surfaceVariant,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.image_outlined,
                              color: colors.textSecondary,
                            ),
                          ),
                        )
                      : Container(
                          color: colors.surfaceVariant,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.image_outlined,
                            color: colors.textSecondary,
                          ),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LicenseBadge(
                      licenseType: artwork.licenseEnum,
                      showIcon: false,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      artwork.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      RupakaFormatters.formatRupiah(artwork.price),
                      style: AppTheme.monoStyle(
                        context,
                        fontSize: 12,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
