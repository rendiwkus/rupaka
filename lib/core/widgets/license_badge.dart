import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Badge jenis lisensi Rupaka (`Personal`, `Komersial`, `Eksklusif`) berbasis warna semantik.
class LicenseBadge extends StatelessWidget {
  const LicenseBadge({
    super.key,
    required this.licenseType,
    this.compact = true,
    this.showIcon = true,
  });

  factory LicenseBadge.fromCode(
    String code, {
    Key? key,
    bool compact = true,
    bool showIcon = true,
  }) {
    return LicenseBadge(
      key: key,
      licenseType: LicenseType.fromValue(code),
      compact: compact,
      showIcon: showIcon,
    );
  }

  final LicenseType licenseType;
  final bool compact;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final (Color accent, IconData icon) = switch (licenseType) {
      LicenseType.personal => (
          colors.success,
          Icons.verified_outlined,
        ),
      LicenseType.commercial => (
          colors.primary,
          Icons.work_outline_rounded,
        ),
      LicenseType.exclusive => (
          colors.warning,
          Icons.workspace_premium_outlined,
        ),
    };

    final label = compact ? licenseType.shortLabel : licenseType.label;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(icon, size: compact ? 13 : 15, color: accent),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: accent,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
