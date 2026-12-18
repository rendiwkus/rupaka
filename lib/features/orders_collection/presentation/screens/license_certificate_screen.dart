import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/rupaka_button.dart';
import '../../../../core/widgets/rupaka_overlays.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/order_model.dart';
import '../../data/collection_repository.dart';
import '../providers/collection_provider.dart';
import '../widgets/certificate_card.dart';

/// Layar Sertifikat Lisensi yang dapat dibuka 100% offline dari snapshot
/// `rupaka_offline_certs_v1` maupun langsung dari `OrderModel` (T24),
/// serta mendukung verifikasi keaslian online via RPC `verify_license_code` (U06).
class LicenseCertificateScreen extends StatefulWidget {
  const LicenseCertificateScreen({
    super.key,
    this.certificate,
    this.orderId,
    this.isOffline = false,
    this.repository,
    this.collectionProvider,
  });

  factory LicenseCertificateScreen.fromOrder(
    OrderModel order, {
    Key? key,
    bool isOffline = false,
    String? fallbackBuyerName,
    CollectionRepository? repository,
  }) {
    return LicenseCertificateScreen(
      key: key,
      certificate: OfflineCertificate.fromOrder(
        order,
        fallbackBuyerName: fallbackBuyerName,
      ),
      isOffline: isOffline,
      repository: repository,
    );
  }

  final OfflineCertificate? certificate;
  final String? orderId;
  final bool isOffline;
  final CollectionRepository? repository;
  final CollectionProvider? collectionProvider;

  @override
  State<LicenseCertificateScreen> createState() =>
      _LicenseCertificateScreenState();
}

class _LicenseCertificateScreenState extends State<LicenseCertificateScreen> {
  late final CollectionProvider _provider;
  late final bool _ownsProvider;
  OfflineCertificate? _certificate;
  bool _isLoading = false;
  late bool _isOffline;

  @override
  void initState() {
    super.initState();
    _ownsProvider = widget.collectionProvider == null;
    _provider = widget.collectionProvider ??
        CollectionProvider(repository: widget.repository);
    _certificate = widget.certificate;
    _isOffline = widget.isOffline;
    if (_certificate == null &&
        widget.orderId != null &&
        widget.orderId!.trim().isNotEmpty) {
      _loadFromCache(widget.orderId!.trim());
    }
  }

  @override
  void dispose() {
    if (_ownsProvider) {
      _provider.dispose();
    }
    super.dispose();
  }

  Future<void> _loadFromCache(String orderId) async {
    setState(() => _isLoading = true);
    final cached = await _provider.loadOfflineCertificates();
    OfflineCertificate? match;
    for (final item in cached) {
      if (item.orderId == orderId) {
        match = item;
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _certificate = match;
      _isOffline = _isOffline || match != null;
      _isLoading = false;
    });
  }

  Future<void> _verifyLicense() async {
    final code = _certificate?.licenseCode.trim() ?? '';
    if (code.isEmpty || code == '-') return;

    final result = await _provider.verifyLicenseCode(code);
    if (!mounted) return;

    if (result != null) {
      showRupakaSnackBar(
        context,
        message: result.isValid
            ? 'Kode lisensi terverifikasi asli di server Rupaka.'
            : 'Kode lisensi tidak ditemukan atau belum disetujui.',
        type: result.isValid
            ? RupakaSnackBarType.success
            : RupakaSnackBarType.danger,
      );
    } else {
      showRupakaSnackBar(
        context,
        message: _provider.verificationError ??
            'Gagal memverifikasi kode lisensi.',
        type: RupakaSnackBarType.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return ChangeNotifierProvider<CollectionProvider>.value(
      value: _provider,
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(title: const Text('Sertifikat Lisensi')),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              OfflineBanner(
                isOffline: _isOffline,
                message: 'Mode Offline — menampilkan sertifikat tersimpan',
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const SingleChildScrollView(
        child: OrderListSkeleton(itemCount: 2),
      );
    }

    final cert = _certificate;
    if (cert == null) {
      return const RupakaEmptyState(
        icon: Icons.verified_outlined,
        title: 'Sertifikat Tidak Ditemukan',
        description:
            'Buka Koleksi Saya saat terhubung ke internet untuk menyimpan sertifikat lisensi di perangkat ini.',
      );
    }

    final hasCode =
        cert.licenseCode.trim().isNotEmpty && cert.licenseCode.trim() != '-';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CertificateCard(certificate: cert),
              const SizedBox(height: 16),
              _LicenseVerificationPanel(
                isOffline: _isOffline,
                hasCode: hasCode,
                onVerify: _verifyLicense,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LicenseVerificationPanel extends StatelessWidget {
  const _LicenseVerificationPanel({
    required this.isOffline,
    required this.hasCode,
    required this.onVerify,
  });

  final bool isOffline;
  final bool hasCode;
  final VoidCallback onVerify;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final provider = context.watch<CollectionProvider>();
    final result = provider.verificationResult;
    final error = provider.verificationError;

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
          RupakaButton(
            label: 'Verifikasi Keaslian',
            icon: Icons.verified_user_outlined,
            variant: RupakaButtonVariant.secondary,
            isLoading: provider.isVerifyingLicense,
            onPressed: (!isOffline && hasCode) ? onVerify : null,
          ),
          if (isOffline) ...[
            const SizedBox(height: 8),
            Text(
              'Verifikasi keaslian online memerlukan koneksi internet.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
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
                    Icons.error_outline_rounded,
                    size: 18,
                    color: colors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (result != null) ...[
            const SizedBox(height: 12),
            _VerificationResultBox(result: result),
          ],
        ],
      ),
    );
  }
}

class _VerificationResultBox extends StatelessWidget {
  const _VerificationResultBox({required this.result});

  final LicenseVerificationResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final accent = result.isValid ? colors.success : colors.danger;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                result.isValid
                    ? Icons.verified_rounded
                    : Icons.gpp_bad_outlined,
                size: 18,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.isValid
                      ? 'Lisensi Valid di Server Rupaka'
                      : 'Kode Lisensi Tidak Valid',
                  style: textTheme.titleSmall?.copyWith(color: accent),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!result.isValid)
            Text(
              'Kode ${result.licenseCode.isEmpty ? '-' : result.licenseCode} tidak ditemukan atau belum berstatus disetujui.',
              style: textTheme.bodySmall?.copyWith(color: colors.textPrimary),
            )
          else ...[
            if (result.artworkTitle != null)
              _ResultLine(label: 'Karya', value: result.artworkTitle!),
            if (result.licenseEnum != null)
              _ResultLine(label: 'Lisensi', value: result.licenseEnum!.label),
            if (result.creatorName != null)
              _ResultLine(label: 'Kreator', value: result.creatorName!),
            if (result.buyerMaskedName != null)
              _ResultLine(
                label: 'Pembeli (Tersamarkan)',
                value: result.buyerMaskedName!,
              ),
            if (result.verifiedAt != null)
              _ResultLine(
                label: 'Terverifikasi',
                value: RupakaFormatters.formatDateTime(result.verifiedAt!),
              ),
          ],
        ],
      ),
    );
  }
}

class _ResultLine extends StatelessWidget {
  const _ResultLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodySmall?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
