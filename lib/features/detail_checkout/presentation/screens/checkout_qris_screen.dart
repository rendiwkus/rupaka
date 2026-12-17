import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/media_picker_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/watermark_overlay.dart';
import '../../../../models/artwork_model.dart';
import '../../data/detail_checkout_repository.dart';
import '../providers/checkout_provider.dart';

/// Layar Checkout QRIS & Unggah Bukti Pembayaran (T19 & T20).
/// Menampilkan ringkasan karya, nominal harga (`JetBrains Mono`), gambar QRIS kreator
/// dalam bingkai putih `#FFFFFF`, serta area unggah bukti transfer via `MediaPickerService`.
class CheckoutQrisScreen extends StatelessWidget {
  const CheckoutQrisScreen({
    super.key,
    required this.artwork,
    this.qrisSignedUrl,
    this.repository,
    this.mediaPickerService,
    this.provider,
  });

  final ArtworkModel artwork;
  final String? qrisSignedUrl;
  final DetailCheckoutRepository? repository;
  final MediaPickerService? mediaPickerService;
  final CheckoutProvider? provider;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider<CheckoutProvider>.value(
        value: provider!,
        child: const _CheckoutQrisView(),
      );
    }

    return ChangeNotifierProvider<CheckoutProvider>(
      create: (_) => CheckoutProvider(
        artwork: artwork,
        qrisSignedUrl: qrisSignedUrl,
        repository: repository,
        mediaPickerService: mediaPickerService,
      ),
      child: const _CheckoutQrisView(),
    );
  }
}

class _CheckoutQrisView extends StatelessWidget {
  const _CheckoutQrisView();

  void _openImageSourceSheet(
    BuildContext context,
    CheckoutProvider provider,
  ) {
    showRupakaSheet<void>(
      context: context,
      title: 'Pilih Bukti Pembayaran',
      builder: (sheetContext) {
        final colors = sheetContext.rupakaColors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RupakaButton(
              label: 'Ambil Foto dari Kamera',
              icon: Icons.camera_alt_outlined,
              variant: RupakaButtonVariant.secondary,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                provider.pickProofImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 10),
            RupakaButton(
              label: 'Pilih dari Galeri',
              icon: Icons.photo_library_outlined,
              variant: RupakaButtonVariant.secondary,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                provider.pickProofImage(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 10),
            Text(
              'Format yang didukung: JPG atau PNG (maks. 5 MB).',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _submit(
    BuildContext context,
    CheckoutProvider provider,
  ) async {
    final order = await provider.submitPaymentProof();
    if (!context.mounted) return;

    if (order == null) {
      if (provider.errorMessage != null) {
        showRupakaSnackBar(
          context,
          message: provider.errorMessage!,
          type: RupakaSnackBarType.danger,
        );
      }
      return;
    }

    showRupakaSnackBar(
      context,
      message: 'Bukti pembayaran terkirim. Menunggu verifikasi kreator.',
      type: RupakaSnackBarType.success,
    );
    Navigator.of(context).pop(order);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final provider = context.watch<CheckoutProvider>();
    final artwork = provider.artwork;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Checkout QRIS')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (!artwork.isActive) ...[
            _CheckoutNoticeBanner(
              icon: Icons.block_rounded,
              color: colors.danger,
              title: 'Karya Tidak Tersedia',
              message:
                  'Karya ini sudah terjual atau tidak aktif sehingga checkout tidak dapat dilanjutkan.',
            ),
            const SizedBox(height: 16),
          ] else if (!provider.hasCreatorQris) ...[
            _CheckoutNoticeBanner(
              icon: Icons.qr_code_2_rounded,
              color: colors.warning,
              title: 'QRIS Belum Tersedia',
              message: 'Kreator belum melengkapi QRIS pembayaran',
            ),
            const SizedBox(height: 16),
          ],
          _ArtworkSummaryCard(artwork: artwork),
          const SizedBox(height: 16),
          if (provider.hasCreatorQris) ...[
            _CreatorQrisCard(
              creatorName: artwork.creatorName ?? 'Kreator Rupaka',
              qrisSignedUrl: provider.qrisSignedUrl!,
            ),
            const SizedBox(height: 16),
          ],
          _ProofUploadCard(
            provider: provider,
            onPickPressed: provider.canCheckout
                ? () => _openImageSourceSheet(context, provider)
                : null,
          ),
          if (provider.errorMessage != null) ...[
            const SizedBox(height: 12),
            _CheckoutNoticeBanner(
              icon: Icons.error_outline_rounded,
              color: colors.danger,
              title: 'Gagal Memproses Bukti',
              message: provider.errorMessage!,
            ),
          ],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: RupakaButton(
              label: 'Kirim Bukti Pembayaran',
              icon: Icons.upload_file_rounded,
              isLoading: provider.isSubmitting,
              onPressed:
                  provider.canSubmit ? () => _submit(context, provider) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutNoticeBanner extends StatelessWidget {
  const _CheckoutNoticeBanner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall?.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtworkSummaryCard extends StatelessWidget {
  const _ArtworkSummaryCard({required this.artwork});

  final ArtworkModel artwork;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final preview = artwork.previewSignedUrl;

    return Container(
      padding: const EdgeInsets.all(14),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                child: SizedBox(
                  width: 72,
                  height: 54,
                  child: WatermarkOverlay(
                    enabled: true,
                    child: (preview != null && preview.trim().isNotEmpty)
                        ? CachedNetworkImage(
                            imageUrl: preview,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const RupakaShimmer(
                              child: RupakaShimmerBox(height: 54, radius: 0),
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
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LicenseBadge(licenseType: artwork.licenseEnum),
                    const SizedBox(height: 6),
                    Text(
                      artwork.title,
                      style: textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      artwork.creatorName ?? 'Kreator Rupaka',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: colors.border),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Pembayaran',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              Text(
                RupakaFormatters.formatRupiah(artwork.price),
                style: AppTheme.monoStyle(
                  context,
                  fontSize: 18,
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreatorQrisCard extends StatelessWidget {
  const _CreatorQrisCard({
    required this.creatorName,
    required this.qrisSignedUrl,
  });

  final String creatorName;
  final String qrisSignedUrl;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('QRIS Pembayaran Kreator', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Pindai QRIS milik $creatorName sesuai nominal di atas, lalu unggah bukti transfernya.',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          Center(
            child: Semantics(
              button: true,
              label: 'Perbesar gambar QRIS kreator',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                onTap: () => showRupakaImageLightbox(
                  context: context,
                  imageProvider: CachedNetworkImageProvider(qrisSignedUrl),
                  caption: 'QRIS $creatorName',
                  showWatermark: false,
                ),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  constraints: const BoxConstraints(
                    maxWidth: 240,
                    maxHeight: 240,
                  ),
                  decoration: BoxDecoration(
                    color: colors.qrisSurface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: colors.border),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CachedNetworkImage(
                      imageUrl: qrisSignedUrl,
                      fit: BoxFit.contain,
                      placeholder: (_, _) => const RupakaShimmer(
                        child: RupakaShimmerBox(height: 200),
                      ),
                      errorWidget: (_, _, _) => Center(
                        child: Icon(
                          Icons.qr_code_2_rounded,
                          size: 40,
                          color: AppColors.qrisFrameForeground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ketuk QRIS untuk memperbesar gambar.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ProofUploadCard extends StatelessWidget {
  const _ProofUploadCard({
    required this.provider,
    required this.onPickPressed,
  });

  final CheckoutProvider provider;
  final VoidCallback? onPickPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final proof = provider.selectedProof;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bukti Transfer QRIS', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Unggah tangkapan layar atau foto struk pembayaran (JPG/PNG, maks. 5 MB).',
            style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 14),
          if (proof == null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: colors.surfaceVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(color: colors.border),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 32,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada bukti transfer dipilih',
                    style: textTheme.titleSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  RupakaButton(
                    label: 'Pilih Bukti Transfer',
                    icon: Icons.add_photo_alternate_outlined,
                    variant: RupakaButtonVariant.secondary,
                    isLoading: provider.isPickingImage,
                    onPressed: onPickPressed,
                  ),
                ],
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.file(
                      proof.file,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: colors.surfaceVariant,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: colors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            proof.fileName,
                            style: textTheme.labelMedium?.copyWith(
                              color: colors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            RupakaFormatters.formatFileSize(proof.sizeBytes),
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus bukti transfer',
                      constraints: const BoxConstraints(
                        minWidth: AppTheme.minTouchTarget,
                        minHeight: AppTheme.minTouchTarget,
                      ),
                      onPressed: provider.isSubmitting
                          ? null
                          : provider.clearSelectedProof,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.danger,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                RupakaButton(
                  label: 'Ganti Bukti Transfer',
                  icon: Icons.swap_horiz_rounded,
                  variant: RupakaButtonVariant.outlined,
                  isLoading: provider.isPickingImage,
                  onPressed: onPickPressed,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
