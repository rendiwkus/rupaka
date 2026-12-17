import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Chip toggle "Terdekat" (GPS Haversine) untuk FilterBar di ExploreScreen.
class NearbyCreatorChip extends StatelessWidget {
  const NearbyCreatorChip({
    super.key,
    required this.isSelected,
    required this.isLoading,
    required this.onTap,
  });

  final bool isSelected;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = context.rupakaColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final backgroundColor =
        isSelected ? colorScheme.primary : colors.surface;
    final borderColor =
        isSelected ? colorScheme.primary : colors.border;
    final foregroundColor =
        isSelected ? colorScheme.onPrimary : colors.textPrimary;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        child: AnimatedContainer(
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(
            minWidth: AppTheme.minTouchTarget,
            minHeight: AppTheme.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusChip),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foregroundColor,
                  ),
                )
              else
                Icon(
                  isSelected
                      ? Icons.near_me_rounded
                      : Icons.near_me_outlined,
                  size: 16,
                  color: foregroundColor,
                ),
              const SizedBox(width: 6),
              Text(
                'Terdekat',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: foregroundColor,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

