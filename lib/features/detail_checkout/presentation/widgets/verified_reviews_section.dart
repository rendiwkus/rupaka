import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../models/review_model.dart';

/// Seksi daftar ulasan pembeli terverifikasi (Verified Reviews) di Detail Karya.
class VerifiedReviewsSection extends StatelessWidget {
  const VerifiedReviewsSection({
    super.key,
    required this.reviews,
  });

  final List<ReviewModel> reviews;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final avg = reviews.isEmpty
        ? null
        : reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ulasan Terverifikasi',
                  style: textTheme.titleMedium,
                ),
              ),
              if (avg != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, size: 18, color: colors.warning),
                    const SizedBox(width: 4),
                    Text(
                      '${avg.toStringAsFixed(1)} (${reviews.length})',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (reviews.isEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.rate_review_outlined,
                  size: 20,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum ada ulasan pembeli',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ulasan hanya dapat ditulis oleh pembeli dengan lisensi terverifikasi.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else ...[
            for (var i = 0; i < reviews.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: 12),
                Divider(color: colors.border),
                const SizedBox(height: 12),
              ],
              _ReviewItem(review: reviews[i]),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReviewItem extends StatelessWidget {
  const _ReviewItem({required this.review});

  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final displayName = (review.buyerName != null &&
            review.buyerName!.trim().isNotEmpty)
        ? review.buyerName!.trim()
        : (review.buyerUsername != null &&
                review.buyerUsername!.trim().isNotEmpty
            ? '@${review.buyerUsername!.trim()}'
            : 'Pembeli Rupaka');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                displayName,
                style: textTheme.titleSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                border: Border.all(
                  color: colors.success.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 13,
                    color: colors.success,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Pembeli Terverifikasi',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var star = 1; star <= 5; star++)
              Icon(
                star <= review.rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 16,
                color: star <= review.rating
                    ? colors.warning
                    : colors.textSecondary,
              ),
            if (review.createdAt != null) ...[
              const SizedBox(width: 8),
              Text(
                RupakaFormatters.formatDate(review.createdAt!),
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          review.comment,
          style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
        ),
      ],
    );
  }
}
