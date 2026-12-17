import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../../core/widgets/rupaka_shimmer.dart';
import '../../../../core/widgets/rupaka_state_views.dart';
import '../../../../models/order_model.dart';
import '../../data/collection_repository.dart';
import '../widgets/certificate_card.dart';

/// Layar Sertifikat Lisensi yang dapat dibuka 100% offline dari snapshot
/// `rupaka_offline_certs_v1` maupun langsung dari `OrderModel` (T24).
class LicenseCertificateScreen extends StatefulWidget {
  const LicenseCertificateScreen({
    super.key,
    this.certificate,
    this.orderId,
    this.isOffline = false,
    this.repository,
  });

  factory LicenseCertificateScreen.fromOrder(
    OrderModel order, {
    Key? key,
    bool isOffline = false,
    String? fallbackBuyerName,
  }) {
    return LicenseCertificateScreen(
      key: key,
      certificate: OfflineCertificate.fromOrder(
        order,
        fallbackBuyerName: fallbackBuyerName,
      ),
      isOffline: isOffline,
    );
  }

  final OfflineCertificate? certificate;
  final String? orderId;
  final bool isOffline;
  final CollectionRepository? repository;

  @override
  State<LicenseCertificateScreen> createState() =>
      _LicenseCertificateScreenState();
}

class _LicenseCertificateScreenState extends State<LicenseCertificateScreen> {
  OfflineCertificate? _certificate;
  bool _isLoading = false;
  late bool _isOffline;

  @override
  void initState() {
    super.initState();
    _certificate = widget.certificate;
    _isOffline = widget.isOffline;
    if (_certificate == null &&
        widget.orderId != null &&
        widget.orderId!.trim().isNotEmpty) {
      _loadFromCache(widget.orderId!.trim());
    }
  }

  Future<void> _loadFromCache(String orderId) async {
    setState(() => _isLoading = true);
    final repo = widget.repository ?? const CollectionRepository();
    final cached = await repo.loadOfflineCertificates();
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

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Sertifikat Lisensi')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // shortcut: hindari mutasi RenderAnimatedSize saat durasi 0 pada OfflineBanner; hapus setelah offline_banner.dart melewati AnimatedSize ketika disableAnimations aktif.
            if (!MediaQuery.disableAnimationsOf(context) || _isOffline)
              OfflineBanner(
                isOffline: _isOffline,
                message: 'Mode Offline — menampilkan sertifikat tersimpan',
              ),
            Expanded(child: _buildBody()),
          ],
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

    if (_certificate == null) {
      return const RupakaEmptyState(
        icon: Icons.verified_outlined,
        title: 'Sertifikat Tidak Ditemukan',
        description:
            'Buka Koleksi Saya saat terhubung ke internet untuk menyimpan sertifikat lisensi di perangkat ini.',
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: CertificateCard(certificate: _certificate!),
        ),
      ),
    );
  }
}
