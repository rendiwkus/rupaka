import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/license_badge.dart';

/// Kartu ringkasan hak guna eksplisit untuk lisensi `Personal`, `Komersial`, atau `Eksklusif`.
class LicenseSummaryCard extends StatelessWidget {
  const LicenseSummaryCard({
    super.key,
    required this.licenseType,
  });

  final LicenseType licenseType;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final spec = _specFor(licenseType);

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
                  'Ringkasan Hak Lisensi',
                  style: textTheme.titleMedium,
                ),
              ),
              LicenseBadge(licenseType: licenseType, compact: false),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            licenseType.summary,
            style: textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 12),
          Divider(color: colors.border),
          const SizedBox(height: 12),
          ...spec.allowed.map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PermissionRow(
                icon: Icons.check_circle_outline_rounded,
                color: colors.success,
                text: point,
              ),
            ),
          ),
          ...spec.restricted.map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PermissionRow(
                icon: Icons.block_rounded,
                color: colors.danger,
                text: point,
              ),
            ),
          ),
        ],
      ),
    );
  }

  _LicenseSpec _specFor(LicenseType type) {
    return switch (type) {
      LicenseType.personal => const _LicenseSpec(
          allowed: [
            'Klaim gratis (Rp 0) dan langsung memperoleh Kode Lisensi RPK.',
            'Dipakai untuk proyek pribadi, belajar, dan portofolio non-komersial.',
            'Akses file asli & sertifikat offline tersimpan di Koleksi Saya.',
          ],
          restricted: [
            'Tidak untuk proyek klien berbayar, iklan, atau produk dijual ulang.',
            'Dilarang mendistribusikan ulang file mentah sebagai aset bebas.',
          ],
        ),
      LicenseType.commercial => const _LicenseSpec(
          allowed: [
            'Digunakan untuk proyek klien, konten promosi, dan produk komersial.',
            'Mencakup hak guna jangka panjang dengan Sertifikat Lisensi resmi.',
            'Pembelian multi-pembeli tetap terbuka selama karya berstatus Active.',
          ],
          restricted: [
            'Bukan kepemilikan eksklusif; pembeli lain masih dapat melisensi karya ini.',
            'Dilarang menjual kembali file sumber asli secara apa adanya.',
          ],
        ),
      LicenseType.exclusive => const _LicenseSpec(
          allowed: [
            'Hak guna penuh untuk kebutuhan komersial, kampanye, dan merek.',
            'Hanya dijual kepada 1 pembeli — karya otomatis berstatus Sold Out.',
            'Dilengkapi Kode Lisensi unik & akses eksklusif ke file asli.',
          ],
          restricted: [
            'Tidak dapat dikembalikan setelah pembayaran diverifikasi kreator.',
            'Tetap wajib menghormati atribusi kreator asli bila disepakati.',
          ],
        ),
    };
  }
}

class _LicenseSpec {
  const _LicenseSpec({
    required this.allowed,
    required this.restricted,
  });

  final List<String> allowed;
  final List<String> restricted;
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
  }
}
