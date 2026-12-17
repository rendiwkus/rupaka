import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';

/// Identitas visual logo geometris Rupaka + wordmark Space Grotesk.
class RupakaBrandMark extends StatelessWidget {
  const RupakaBrandMark({
    super.key,
    this.iconSize = 36,
    this.showWordmark = true,
    this.wordmarkSize = 24,
  });

  final double iconSize;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(iconSize * 0.26),
          ),
          child: CustomPaint(
            painter: _RupakaGlyphPainter(foreground: colors.onPrimary),
          ),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Text(
            AppConstants.appName,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: wordmarkSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ],
    );
  }
}

class _RupakaGlyphPainter extends CustomPainter {
  const _RupakaGlyphPainter({required this.foreground});

  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = foreground
      ..style = PaintingStyle.fill;

    // Bingkai karya miring halus + monogram R editorial
    final frameRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.22,
        size.height * 0.2,
        size.width * 0.56,
        size.height * 0.6,
      ),
      Radius.circular(size.width * 0.1),
    );
    canvas.drawRRect(frameRect, stroke);

    // Garis diagonal aksen lisensi & titik sudut
    canvas.drawLine(
      Offset(size.width * 0.34, size.height * 0.64),
      Offset(size.width * 0.66, size.height * 0.36),
      stroke,
    );
    canvas.drawCircle(
      Offset(size.width * 0.39, size.height * 0.38),
      size.width * 0.065,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RupakaGlyphPainter oldDelegate) =>
      oldDelegate.foreground != foreground;
}
