import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/license_badge.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../auth_profile/presentation/widgets/rupaka_brand_mark.dart';
import '../../data/collection_repository.dart';
import 'license_qr_code.dart';

/// Kartu Sertifikat Lisensi bergaya editorial dengan border tipis ganda,
/// logo resmi Rupaka, kode lisensi `JetBrains Mono`, dan tombol salin `Salin -> Disalin` (T24).
class CertificateCard extends StatefulWidget {
  const CertificateCard({
    super.key,
    required this.certificate,
  });

  final OfflineCertificate certificate;

  @override
  State<CertificateCard> createState() => _CertificateCardState();
}

class _CertificateCardState extends State<CertificateCard> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyLicenseCode() async {
    final code = widget.certificate.licenseCode.trim();
    if (code.isEmpty || code == '-') return;

    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();

    if (!mounted) return;
    _resetTimer?.cancel();
    setState(() => _copied = true);
    showRupakaSnackBar(
      context,
      message: 'Kode lisensi disalin',
      type: RupakaSnackBarType.success,
    );

    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final cert = widget.certificate;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final hasPreview = cert.previewSignedUrl != null &&
        cert.previewSignedUrl!.trim().isNotEmpty;
    final verifiedText = cert.verifiedAt != null
        ? RupakaFormatters.formatDateTime(cert.verifiedAt!)
        : '-';
    final canCopy =
        cert.licenseCode.trim().isNotEmpty && cert.licenseCode.trim() != '-';

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border, width: 1.5),
      ),
      padding: const EdgeInsets.all(6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusChip),
          border: Border.all(color: colors.border, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const RupakaBrandMark(iconSize: 28, wordmarkSize: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                      border: Border.all(
                        color: colors.success.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: colors.success,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'TERVERIFIKASI',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'SERTIFIKAT LISENSI KARYA DIGITAL',
                style: textTheme.labelSmall?.copyWith(
                  color: colors.textSecondary,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Divider(color: colors.border),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
                child: Column(
                  children: [
                    Text(
                      'Kode Lisensi',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SelectableText(
                        cert.licenseCode,
                        textAlign: TextAlign.center,
                        style: AppTheme.monoStyle(
                          context,
                          fontSize: 22,
                          letterSpacing: 1.2,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    if (canCopy) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        button: true,
                        label: _copied
                            ? 'Kode lisensi disalin'
                            : 'Salin kode lisensi ${cert.licenseCode}',
                        child: Material(
                          color: _copied
                              ? colors.success.withValues(alpha: 0.14)
                              : colors.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusControl),
                            side: BorderSide(
                              color: _copied ? colors.success : colors.border,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: _copyLicenseCode,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 120,
                                minHeight: AppTheme.minTouchTarget,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: AnimatedSwitcher(
                                  duration: disableAnimations
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  child: Row(
                                    key: ValueKey<bool>(_copied),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _copied
                                            ? Icons.check_rounded
                                            : Icons.copy_rounded,
                                        size: 18,
                                        color: _copied
                                            ? colors.success
                                            : colors.textPrimary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _copied ? 'Disalin' : 'Salin',
                                        style: textTheme.labelLarge?.copyWith(
                                          color: _copied
                                              ? colors.success
                                              : colors.textPrimary,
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
                    ],
                  ],
                ),
              ),
              if (hasPreview) ...[
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                  child: SizedBox(
                    height: 152,
                    width: double.infinity,
                    child: CachedNetworkImage(
                      imageUrl: cert.previewSignedUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => const RupakaShimmer(
                        child: RupakaShimmerBox(height: 152, radius: 0),
                      ),
                      errorWidget: (_, _, _) => ColoredBox(
                        color: colors.surfaceVariant,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                size: 28,
                                color: colors.textSecondary,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pratinjau tersedia saat online',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _CertificateField(
                label: 'Judul Karya',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cert.artworkTitle,
                      style: textTheme.titleMedium,
                    ),
                    if (cert.isArtworkArchived) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.archive_outlined,
                            size: 14,
                            color: colors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Diarsipkan oleh kreator (hak akses Anda tetap aktif)',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Divider(color: colors.border),
              _CertificateField(
                label: 'Jenis Lisensi',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LicenseBadge(
                      licenseType: cert.licenseEnum,
                      compact: false,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cert.licenseEnum.summary,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: colors.border),
              _CertificateField(
                label: 'Kreator',
                child: Text(
                  cert.creatorName,
                  style: textTheme.bodyLarge,
                ),
              ),
              Divider(color: colors.border),
              _CertificateField(
                label: 'Pemegang Lisensi',
                child: Text(
                  cert.buyerName,
                  style: textTheme.bodyLarge,
                ),
              ),
              Divider(color: colors.border),
              _CertificateField(
                label: 'Tanggal Verifikasi',
                child: Text(
                  verifiedText,
                  style: textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 8),
              Divider(color: colors.border),
              if (canCopy) ...[
                const SizedBox(height: 16),
                Column(
                  children: [
                    Text(
                      'QR Verifikasi Lisensi',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LicenseQrCode(
                      data: CollectionRepository.buildVerificationUrl(
                        cert.licenseCode,
                      ),
                      licenseCode: cert.licenseCode,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      CollectionRepository.buildVerificationUrl(
                        cert.licenseCode,
                      ).replaceFirst('https://', ''),
                      textAlign: TextAlign.center,
                      style: AppTheme.monoStyle(
                        context,
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: colors.border),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.offline_pin_outlined,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Tersimpan lokal untuk bukti hak guna offline di perangkat ini.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CertificateField extends StatelessWidget {
  const _CertificateField({
    required this.label,
    required this.child,
  });

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}
