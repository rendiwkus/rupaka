import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../models/artwork_model.dart';

/// Kartu karya digital untuk grid Explore (border 1px, elevation 0, tanpa nested card).
class ArtworkCard extends StatelessWidget {
  const ArtworkCard({
    super.key,
    required this.artwork,
    required this.onTap,
    this.index = 0,
  });

  final ArtworkModel artwork;
  final VoidCallback onTap;
  final int index;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final card = _buildCard(context);

    if (disableAnimations) return card;

    // Stagger halus 40ms/item (dibatasi 8 item pertama agar scroll panjang tetap instan).
    final delayMs = (index.clamp(0, 8)) * 40;
    const baseDurationMs = 360;
    final totalMs = baseDurationMs + delayMs;
    final startFraction = delayMs / totalMs;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      curve: Interval(startFraction, 1.0, curve: Curves.easeOutExpo),
      child: card,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 12),
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final colors = context.rupakaColors;

    final imageUrl = _resolvePreviewUrl();
    final creatorLabel = _resolveCreatorLabel();
    final locationLabel = _resolveLocationLabel();
    final priceText = RupakaFormatters.formatRupiah(
      artwork.price,
      zeroAsFree: true,
    );

    return Material(
      color: colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        side: BorderSide(color: colors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'artwork-${artwork.id}',
                    child: _buildPreviewImage(imageUrl, colors),
                  ),
                  if (artwork.isSoldOut)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: _SoldOutPill(
                        backgroundColor: colors.danger,
                        foregroundColor: colorScheme.onError,
                        textTheme: textTheme,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: LicenseBadge(
                            licenseType: artwork.licenseEnum,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      artwork.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          locationLabel != null
                              ? Icons.location_on_outlined
                              : Icons.person_outline_rounded,
                          size: 13,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            locationLabel != null
                                ? '$creatorLabel · $locationLabel'
                                : creatorLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            priceText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.monoStyle(
                              context,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: artwork.isFree
                                  ? colors.success
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (!artwork.isFree)
                          Text(
                            'Berbayar',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewImage(String? imageUrl, RupakaColors colors) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return _ImagePlaceholder(colors: colors, icon: Icons.image_outlined);
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (context, url) => _ImagePlaceholder(
        colors: colors,
        icon: Icons.image_outlined,
      ),
      errorWidget: (context, url, error) => _ImagePlaceholder(
        colors: colors,
        icon: Icons.broken_image_outlined,
      ),
    );
  }

  String? _resolvePreviewUrl() {
    final signed = artwork.previewSignedUrl?.trim();
    if (signed != null && signed.isNotEmpty) return signed;

    final raw = artwork.previewUrl.trim();
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    return null;
  }

  String _resolveCreatorLabel() {
    final name = artwork.creatorName?.trim();
    if (name != null && name.isNotEmpty) return name;

    final username = artwork.creatorUsername?.trim();
    if (username != null && username.isNotEmpty) return '@$username';

    return 'Kreator Rupaka';
  }

  String? _resolveLocationLabel() {
    if (artwork.distanceKm != null) {
      return RupakaFormatters.formatDistanceKm(artwork.distanceKm!);
    }

    final artworkCity = artwork.city?.trim();
    if (artworkCity != null && artworkCity.isNotEmpty) return artworkCity;

    final creatorCity = artwork.creatorCity?.trim();
    if (creatorCity != null && creatorCity.isNotEmpty) return creatorCity;

    return null;
  }
}

class _SoldOutPill extends StatelessWidget {
  const _SoldOutPill({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.textTheme,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      ),
      child: Text(
        'SOLD OUT',
        style: textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({
    required this.colors,
    required this.icon,
  });

  final RupakaColors colors;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: colors.surfaceVariant,
      child: Center(
        child: Icon(
          icon,
          size: 28,
          color: colors.textSecondary,
        ),
      ),
    );
  }
}

