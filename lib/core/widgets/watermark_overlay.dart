import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Overlay watermark diagonal `"RUPAKA • PREVIEW"` untuk karya berbayar
/// yang belum dimiliki oleh pengguna login.
class WatermarkOverlay extends StatelessWidget {
  const WatermarkOverlay({
    super.key,
    this.child,
    this.text = 'RUPAKA • PREVIEW',
    this.enabled = true,
  });

  final Widget? child;
  final String text;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final watermark = IgnorePointer(
      child: ClipRect(
        child: CustomPaint(
          painter: _DiagonalWatermarkPainter(
            text: text,
            foreground: AppColors.lightboxForeground,
            shadow: AppColors.darkBackground,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );

    if (child == null) {
      return enabled ? watermark : const SizedBox.shrink();
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        child!,
        if (enabled) Positioned.fill(child: watermark),
      ],
    );
  }
}

class _DiagonalWatermarkPainter extends CustomPainter {
  const _DiagonalWatermarkPainter({
    required this.text,
    required this.foreground,
    required this.shadow,
  });

  final String text;
  final Color foreground;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: foreground.withValues(alpha: 0.42),
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.6,
          shadows: [
            Shadow(
              color: shadow.withValues(alpha: 0.45),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final diagonal = math.sqrt(size.width * size.width + size.height * size.height);
    final stepX = textPainter.width + 52;
    final stepY = textPainter.height + 46;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 6);

    for (double y = -diagonal; y <= diagonal; y += stepY) {
      final rowOffset = ((y / stepY).round().isOdd) ? stepX / 2 : 0.0;
      for (double x = -diagonal; x <= diagonal; x += stepX) {
        textPainter.paint(canvas, Offset(x + rowOffset, y));
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DiagonalWatermarkPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.foreground != foreground ||
      oldDelegate.shadow != shadow;
}
