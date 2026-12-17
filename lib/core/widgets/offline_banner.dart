import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Banner mode offline yang dapat mengembang/menutup halus (`AnimatedSize` + `AnimatedOpacity`).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.isOffline,
    this.message = 'Mode Offline — menampilkan data tersimpan',
    this.onRetry,
    this.margin = const EdgeInsets.fromLTRB(16, 12, 16, 0),
  });

  final bool isOffline;
  final String message;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);

    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutExpo,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        opacity: isOffline ? 1.0 : 0.0,
        duration: duration,
        curve: Curves.easeOutExpo,
        child: isOffline
            ? Padding(
                padding: margin,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.42),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 18,
                        color: colors.warning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (onRetry != null)
                        TextButton(
                          onPressed: onRetry,
                          style: TextButton.styleFrom(
                            foregroundColor: colors.warning,
                            minimumSize: const Size(48, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Muat Ulang'),
                        ),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}
