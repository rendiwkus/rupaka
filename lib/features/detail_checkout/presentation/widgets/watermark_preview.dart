import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/watermark_overlay.dart';

/// Pratinjau karya ber-Hero dengan `WatermarkOverlay` diagonal kondisional
/// dan dukungan tap untuk membuka `showRupakaImageLightbox` (pinch-to-zoom).
class WatermarkPreview extends StatelessWidget {
  const WatermarkPreview({
    super.key,
    required this.artworkId,
    required this.title,
    required this.imageUrl,
    required this.showWatermark,
    this.isSoldOut = false,
  });

  final String artworkId;
  final String title;
  final String? imageUrl;
  final bool showWatermark;
  final bool isSoldOut;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    final imageContent = hasImage
        ? CachedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            placeholder: (_, _) => const RupakaShimmer(
              child: RupakaShimmerBox(height: 240, radius: 0),
            ),
            errorWidget: (_, _, _) => _PreviewPlaceholder(colors: colors),
          )
        : _PreviewPlaceholder(colors: colors);

    final heroPreview = Hero(
      tag: 'artwork-$artworkId',
      child: WatermarkOverlay(
        enabled: showWatermark,
        child: imageContent,
      ),
    );

    return Semantics(
      button: hasImage,
      label: hasImage
          ? 'Perbesar pratinjau karya $title'
          : 'Pratinjau karya $title tidak tersedia',
      child: Material(
        color: colors.surfaceVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: hasImage
              ? () => showRupakaImageLightbox(
                    context: context,
                    imageProvider: CachedNetworkImageProvider(imageUrl!),
                    heroTag: 'artwork-$artworkId',
                    caption: title,
                    showWatermark: showWatermark,
                  )
              : null,
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                heroPreview,
                if (isSoldOut)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colors.danger,
                        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                      ),
                      child: Text(
                        'Sold Out',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                if (hasImage)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightboxBackdrop.withValues(
                            alpha: 0.78,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusChip,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.zoom_in_rounded,
                              size: 16,
                              color: AppColors.lightboxForeground,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Perbesar',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.lightboxForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder({required this.colors});

  final RupakaColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: colors.surfaceVariant,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 40,
        color: colors.textSecondary,
      ),
    );
  }
}
