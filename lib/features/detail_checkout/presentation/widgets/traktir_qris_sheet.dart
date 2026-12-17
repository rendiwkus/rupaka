import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';

/// Bottom sheet sukarela "Traktir Kreator (QRIS)" dengan bingkai putih murni (`#FFFFFF`)
/// + padding 12dp agar selalu mudah dipindai di Light maupun Dark Mode (T18).
class TraktirQrisSheet extends StatelessWidget {
  const TraktirQrisSheet({
    super.key,
    required this.creatorName,
    required this.qrisImageUrl,
  });

  final String creatorName;
  final String qrisImageUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Dukung $creatorName secara sukarela dengan memindai kode QRIS di bawah ini.',
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 16),
          Center(
            child: Semantics(
              button: true,
              label: 'Perbesar QRIS kreator $creatorName',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                onTap: () => showRupakaImageLightbox(
                  context: context,
                  imageProvider: CachedNetworkImageProvider(qrisImageUrl),
                  caption: 'QRIS $creatorName',
                  showWatermark: false,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(
                    maxWidth: 260,
                    maxHeight: 260,
                  ),
                  decoration: BoxDecoration(
                    color: colors.qrisSurface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: colors.border),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CachedNetworkImage(
                      imageUrl: qrisImageUrl,
                      fit: BoxFit.contain,
                      placeholder: (_, _) => const RupakaShimmer(
                        child: RupakaShimmerBox(height: 220),
                      ),
                      errorWidget: (_, _, _) => Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.qr_code_2_rounded,
                              size: 40,
                              color: AppColors.qrisFrameForeground,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Gagal memuat gambar QRIS',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.qrisFrameForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Ketuk QRIS untuk memperbesar gambar sebelum dipindai.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 18),
          RupakaButton(
            label: 'Selesai',
            variant: RupakaButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
