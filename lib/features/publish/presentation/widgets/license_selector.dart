import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Pemilih 3 tingkat lisensi Rupaka (`Personal`, `Komersial`, `Eksklusif`)
/// dalam bentuk kartu radio dengan border 1px tanpa nested card.
class LicenseSelector extends StatelessWidget {
  const LicenseSelector({
    super.key,
    required this.selectedLicense,
    required this.onChanged,
    this.enabled = true,
  });

  final LicenseType selectedLicense;
  final ValueChanged<LicenseType> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final licenses = LicenseType.values;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < licenses.length; i++) ...[
          _LicenseRadioCard(
            license: licenses[i],
            selected: licenses[i] == selectedLicense,
            enabled: enabled,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(licenses[i]);
            },
          ),
          if (i < licenses.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _LicenseRadioCard extends StatelessWidget {
  const _LicenseRadioCard({
    required this.license,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final LicenseType license;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final (Color accent, String tagLabel) = switch (license) {
      LicenseType.personal => (colors.success, 'Rp 0'),
      LicenseType.commercial => (colors.primary, 'Berbayar'),
      LicenseType.exclusive => (colors.warning, '1x Jual'),
    };

    final borderColor = selected ? accent : colors.border;
    final backgroundColor =
        selected ? accent.withValues(alpha: 0.08) : colors.surface;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${license.label}. ${license.summary}',
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          side: BorderSide(
            color: borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTheme.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: _RadioDot(
                      selected: selected,
                      accentColor: accent,
                      inactiveBorderColor: colors.border,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                license.label,
                                style: textTheme.titleSmall?.copyWith(
                                  color: enabled
                                      ? colors.textPrimary
                                      : colors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusChip,
                                ),
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                tagLabel,
                                style: AppTheme.monoStyle(
                                  context,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          license.summary,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  const _RadioDot({
    required this.selected,
    required this.accentColor,
    required this.inactiveBorderColor,
  });

  final bool selected;
  final Color accentColor;
  final Color inactiveBorderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? accentColor : inactiveBorderColor,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor,
                ),
              ),
            )
          : null,
    );
  }
}
