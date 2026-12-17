import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'rupaka_button.dart';
import 'watermark_overlay.dart';

enum RupakaSnackBarType { info, success, warning, danger }

/// 1. Modal Bottom Sheet standar Rupaka (radius atas 20dp, drag-handle tengah).
Future<T?> showRupakaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: true,
    sheetAnimationStyle: AnimationStyle(
      duration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 320),
      reverseDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutExpo,
    ),
    builder: (sheetContext) {
      final colors = sheetContext.rupakaColors;
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;

      return Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (title != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup',
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: colors.border),
              ] else
                const SizedBox(height: 8),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: builder(sheetContext),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// 2. Confirmation Dialog dengan animasi pop halus (240ms easeOutBack)
/// khusus untuk aksi kritis/destruktif (Approve Eksklusif, Tolak, Arsip, Logout).
Future<bool?> showRupakaDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Konfirmasi',
  String cancelLabel = 'Batal',
  bool isDestructive = false,
  Widget? content,
  bool Function()? canConfirm,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup dialog',
    barrierColor: AppColors.darkBackground.withValues(alpha: 0.56),
    transitionDuration: disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, _, _) {
      final colors = dialogContext.rupakaColors;
      final textTheme = Theme.of(dialogContext).textTheme;

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Material(
              color: colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                side: BorderSide(color: colors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    if (content != null) ...[
                      const SizedBox(height: 16),
                      content,
                    ],
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: RupakaButton(
                            label: cancelLabel,
                            variant: RupakaButtonVariant.outlined,
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RupakaButton(
                            label: confirmLabel,
                            variant: isDestructive
                                ? RupakaButtonVariant.danger
                                : RupakaButtonVariant.primary,
                            onPressed: () {
                              if (canConfirm != null && !canConfirm()) return;
                              Navigator.of(dialogContext).pop(true);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, _, child) {
      if (disableAnimations) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// 3. Floating Toast / SnackBar dengan indikator warna semantik.
void showRupakaSnackBar(
  BuildContext context, {
  required String message,
  RupakaSnackBarType type = RupakaSnackBarType.info,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 3),
}) {
  final colors = context.rupakaColors;
  final (Color accent, IconData icon) = switch (type) {
    RupakaSnackBarType.info => (colors.primary, Icons.info_outline_rounded),
    RupakaSnackBarType.success => (
        colors.success,
        Icons.check_circle_outline_rounded,
      ),
    RupakaSnackBarType.warning => (
        colors.warning,
        Icons.warning_amber_rounded,
      ),
    RupakaSnackBarType.danger => (
        colors.danger,
        Icons.error_outline_rounded,
      ),
  };

  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.2),
        ),
        content: Row(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.textPrimary,
                    ),
              ),
            ),
          ],
        ),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: accent,
                onPressed: onAction,
              )
            : null,
      ),
    );
}

/// 4. Full-Screen Image Lightbox (220ms fade + InteractiveViewer pinch-to-zoom).
/// Tetap melapisi `WatermarkOverlay` jika [showWatermark] bernilai true.
Future<void> showRupakaImageLightbox({
  required BuildContext context,
  required ImageProvider imageProvider,
  String? heroTag,
  String? caption,
  bool showWatermark = false,
}) {
  final disableAnimations = MediaQuery.disableAnimationsOf(context);

  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: true,
      transitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 220),
      reverseTransitionDuration: disableAnimations
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (lightboxContext, _, _) {
        final imageWidget = Image(
          image: imageProvider,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.broken_image_outlined,
            size: 48,
            color: AppColors.lightboxForeground,
          ),
        );

        final protectedImage = WatermarkOverlay(
          enabled: showWatermark,
          child: imageWidget,
        );

        return Scaffold(
          backgroundColor: AppColors.lightboxBackdrop,
          body: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Center(
                      child: heroTag != null
                          ? Hero(tag: heroTag, child: protectedImage)
                          : protectedImage,
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: IconButton(
                    tooltip: 'Tutup pratinjau',
                    style: IconButton.styleFrom(
                      backgroundColor:
                          AppColors.darkSurface.withValues(alpha: 0.72),
                      foregroundColor: AppColors.lightboxForeground,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Navigator.of(lightboxContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
                if (caption != null && caption.trim().isNotEmpty)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: IgnorePointer(
                      child: Text(
                        caption,
                        textAlign: TextAlign.center,
                        style: Theme.of(lightboxContext)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.lightboxForeground),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      transitionsBuilder: (_, animation, _, child) {
        if (disableAnimations) return child;
        return FadeTransition(opacity: animation, child: child);
      },
    ),
  );
}
