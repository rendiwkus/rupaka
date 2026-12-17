import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// Layar pengaturan QRIS kreator (FR-04).
/// Bingkai pratinjau QRIS selalu putih murni (`colors.qrisSurface` = #FFFFFF)
/// dengan padding 12dp baik di Light maupun Dark Mode agar kode QR mudah dipindai.
class QrisSetupScreen extends StatefulWidget {
  const QrisSetupScreen({super.key});

  @override
  State<QrisSetupScreen> createState() => _QrisSetupScreenState();
}

class _QrisSetupScreenState extends State<QrisSetupScreen> {
  Future<void> _selectImageSource() async {
    final source = await showRupakaSheet<ImageSource>(
      context: context,
      title: 'Pilih Gambar QRIS',
      builder: (sheetContext) {
        final colors = sheetContext.rupakaColors;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: colors.primary),
              title: const Text('Pilih dari Galeri'),
              subtitle: const Text('Format JPG atau PNG (maks. 5 MB)'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            Divider(color: colors.border),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: colors.primary),
              title: const Text('Ambil dari Kamera'),
              subtitle: const Text('Foto kode QRIS dengan pencahayaan jelas'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        );
      },
    );

    if (source == null || !mounted) return;
    final provider = context.read<ProfileProvider>();
    final picked = await provider.pickQrisImage(source: source);
    if (!mounted) return;
    if (!picked && provider.actionError != null) {
      showRupakaSnackBar(
        context,
        message: provider.actionError!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  Future<void> _saveQris() async {
    final userId = context.read<AuthProvider>().currentUser?.id;
    if (userId == null) return;

    final provider = context.read<ProfileProvider>();
    final success = await provider.saveSelectedQris(userId);
    if (!mounted) return;

    if (success) {
      showRupakaSnackBar(
        context,
        message: 'Gambar QRIS kreator berhasil diperbarui.',
        type: RupakaSnackBarType.success,
      );
    } else if (provider.actionError != null) {
      showRupakaSnackBar(
        context,
        message: provider.actionError!,
        type: RupakaSnackBarType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final provider = context.watch<ProfileProvider>();
    final pendingFile = provider.pendingQrisFile;
    final savedSignedUrl = provider.profile?.qrisSignedUrl;
    final hasSavedQris = provider.profile?.hasQris ?? false;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: const Text('Atur QRIS Kreator'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Pratinjau Kode QRIS', style: textTheme.titleMedium),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: (hasSavedQris ? colors.success : colors.warning)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                    border: Border.all(
                      color: (hasSavedQris ? colors.success : colors.warning)
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    hasSavedQris ? 'Terpasang' : 'Belum Diatur',
                    style: textTheme.labelSmall?.copyWith(
                      color: hasSavedQris ? colors.success : colors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Bingkai QRIS selalu berlatar putih murni di Light maupun Dark Mode agar kode QR terbaca kamera pemindai.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // Bingkai QRIS putih murni (#FFFFFF) + padding 12dp wajib di Light & Dark Mode
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Container(
                  key: const Key('qris-white-frame'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.qrisSurface,
                    borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                    border: Border.all(color: colors.border),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _buildQrisPreviewContent(
                      context: context,
                      pendingFile: pendingFile,
                      savedSignedUrl: savedSignedUrl,
                    ),
                  ),
                ),
              ),
            ),
            if (pendingFile != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 18,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${pendingFile.fileName} (${RupakaFormatters.formatFileSize(pendingFile.sizeBytes)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: provider.isUploadingQris
                        ? null
                        : provider.clearPendingQris,
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 20),

            RupakaButton(
              label: hasSavedQris || pendingFile != null
                  ? 'Ganti Gambar QRIS'
                  : 'Pilih Gambar QRIS',
              icon: Icons.add_photo_alternate_outlined,
              variant: RupakaButtonVariant.secondary,
              onPressed: provider.isUploadingQris ? null : _selectImageSource,
            ),
            const SizedBox(height: 10),
            RupakaButton(
              label: 'Simpan QRIS',
              icon: Icons.cloud_upload_outlined,
              isLoading: provider.isUploadingQris,
              onPressed:
                  pendingFile == null || provider.isUploadingQris ? null : _saveQris,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Gunakan gambar JPG atau PNG maksimal 5 MB dengan seluruh sudut kode QR terlihat jelas.',
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQrisPreviewContent({
    required BuildContext context,
    required dynamic pendingFile,
    required String? savedSignedUrl,
  }) {
    if (pendingFile != null) {
      final imageProvider = FileImage(pendingFile.file);
      return GestureDetector(
        onTap: () => showRupakaImageLightbox(
          context: context,
          imageProvider: imageProvider,
          caption: 'Pratinjau QRIS baru',
        ),
        child: Image(
          image: imageProvider,
          fit: BoxFit.contain,
        ),
      );
    }

    if (savedSignedUrl != null && savedSignedUrl.isNotEmpty) {
      final imageProvider = CachedNetworkImageProvider(savedSignedUrl);
      return GestureDetector(
        onTap: () => showRupakaImageLightbox(
          context: context,
          imageProvider: imageProvider,
          caption: 'QRIS Kreator Rupaka',
        ),
        child: CachedNetworkImage(
          imageUrl: savedSignedUrl,
          fit: BoxFit.contain,
          placeholder: (_, _) => const Center(
            child: Icon(
              Icons.qr_code_2_rounded,
              size: 56,
              color: AppColors.qrisFrameForeground,
            ),
          ),
          errorWidget: (_, _, _) => const _EmptyQrisPlaceholder(
            label: 'Gagal memuat gambar QRIS',
          ),
        ),
      );
    }

    return const _EmptyQrisPlaceholder(
      label: 'Belum ada gambar QRIS',
    );
  }
}

class _EmptyQrisPlaceholder extends StatelessWidget {
  const _EmptyQrisPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.qr_code_2_rounded,
          size: 72,
          color: AppColors.qrisFrameForeground.withValues(alpha: 0.72),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.qrisFrameForeground.withValues(alpha: 0.78),
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}
