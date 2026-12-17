import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../models/order_model.dart';
import 'order_status_badge.dart';

/// Kartu pesanan masuk kreator (border 1px, tanpa nested card) dengan pratinjau
/// bukti transfer yang dapat diperbesar dan tombol verifikasi `Setujui`/`Tolak`.
class OrderVerificationCard extends StatelessWidget {
  const OrderVerificationCard({
    super.key,
    required this.order,
    this.isProcessing = false,
    this.disableActions = false,
    this.onPreviewProof,
    this.onApprove,
    this.onReject,
  });

  final OrderModel order;
  final bool isProcessing;
  final bool disableActions;
  final VoidCallback? onPreviewProof;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final title = (order.artworkTitle?.trim().isNotEmpty ?? false)
        ? order.artworkTitle!.trim()
        : 'Karya Digital';
    final buyerName = (order.buyerName?.trim().isNotEmpty ?? false)
        ? order.buyerName!.trim()
        : 'Pembeli Rupaka';
    final buyerHandle = (order.buyerUsername?.trim().isNotEmpty ?? false)
        ? '@${order.buyerUsername!.trim()}'
        : null;
    final licenseCodeRaw = order.artworkLicenseType ??
        (order.amount == 0
            ? LicenseType.personal.value
            : LicenseType.commercial.value);
    final hasProofUrl = order.paymentProofSignedUrl != null &&
        order.paymentProofSignedUrl!.isNotEmpty;
    final hasStoredProof =
        order.paymentProofUrl != null && order.paymentProofUrl!.trim().isNotEmpty;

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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  LicenseBadge.fromCode(licenseCodeRaw),
                  OrderStatusBadge(status: order.statusEnum),
                ],
              ),
              if (order.createdAt != null)
                Text(
                  RupakaFormatters.formatDateTime(order.createdAt!),
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: colors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  buyerHandle != null ? '$buyerName • $buyerHandle' : buyerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            RupakaFormatters.formatRupiah(order.amount, zeroAsFree: true),
            style: AppTheme.monoStyle(
              context,
              fontSize: 17,
              color: colors.textPrimary,
            ),
          ),
          if (hasProofUrl) ...[
            const SizedBox(height: 14),
            Text(
              'Bukti Transfer QRIS',
              style: textTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              button: true,
              label: 'Perbesar bukti transfer untuk $title',
              child: Material(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPreviewProof,
                  child: SizedBox(
                    height: 164,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Hero(
                          tag: 'order-proof-${order.id}',
                          child: CachedNetworkImage(
                            imageUrl: order.paymentProofSignedUrl!,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const RupakaShimmer(
                              child: RupakaShimmerBox(height: 164, radius: 0),
                            ),
                            errorWidget: (_, _, _) => Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.broken_image_outlined,
                                    size: 28,
                                    color: colors.textSecondary,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Gagal memuat pratinjau',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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
                                color: AppColors.darkSurface
                                    .withValues(alpha: 0.8),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusChip),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    size: 15,
                                    color: AppColors.lightboxForeground,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Ketuk untuk perbesar',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.lightboxForeground,
                                      fontWeight: FontWeight.w600,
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
            ),
          ] else if (hasStoredProof) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.image_not_supported_outlined,
                  size: 16,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Pratinjau bukti transfer tidak dapat dimuat saat ini.',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          if (order.isApproved &&
              (order.licenseCode?.trim().isNotEmpty ?? false)) ...[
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
                    order.licenseCode!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.monoStyle(
                      context,
                      fontSize: 13,
                      color: colors.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (order.isRejected &&
              (order.rejectionReason?.trim().isNotEmpty ?? false)) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppTheme.radiusChip),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: colors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alasan: ${order.rejectionReason!.trim()}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (order.isPending) ...[
            const SizedBox(height: 16),
            Divider(color: colors.border),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: RupakaButton(
                    label: 'Tolak',
                    icon: Icons.close_rounded,
                    variant: RupakaButtonVariant.outlined,
                    onPressed: disableActions ? null : onReject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RupakaButton(
                    label: 'Setujui',
                    icon: Icons.check_rounded,
                    variant: RupakaButtonVariant.primary,
                    isLoading: isProcessing,
                    onPressed: disableActions ? null : onApprove,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
