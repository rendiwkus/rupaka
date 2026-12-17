import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';

/// Divider "atau lanjutkan dengan" dan 2 tombol logo bulat sejajar (52x52dp, jarak 14dp)
/// untuk Google & Facebook (tanpa Apple sesuai ruang lingkup PRD).
class OAuthButtonRow extends StatelessWidget {
  const OAuthButtonRow({
    super.key,
    required this.onSelectProvider,
    this.loadingProvider,
    this.disabled = false,
  });

  final ValueChanged<OAuthProvider> onSelectProvider;
  final OAuthProvider? loadingProvider;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: colors.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'atau lanjutkan dengan',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            Expanded(child: Divider(color: colors.border)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CircularOAuthButton(
              semanticLabel: 'Lanjutkan dengan Google',
              isLoading: loadingProvider == OAuthProvider.google,
              disabled: disabled || loadingProvider != null,
              onPressed: () => onSelectProvider(OAuthProvider.google),
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CustomPaint(painter: _GoogleLogoPainter()),
              ),
            ),
            const SizedBox(width: 14),
            _CircularOAuthButton(
              semanticLabel: 'Lanjutkan dengan Facebook',
              isLoading: loadingProvider == OAuthProvider.facebook,
              disabled: disabled || loadingProvider != null,
              onPressed: () => onSelectProvider(OAuthProvider.facebook),
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CustomPaint(painter: _FacebookLogoPainter()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CircularOAuthButton extends StatelessWidget {
  const _CircularOAuthButton({
    required this.semanticLabel,
    required this.isLoading,
    required this.disabled,
    required this.onPressed,
    required this.child,
  });

  final String semanticLabel;
  final bool isLoading;
  final bool disabled;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;

    return Semantics(
      button: true,
      enabled: !disabled,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: Material(
          color: colors.surface,
          shape: CircleBorder(
            side: BorderSide(color: colors.border, width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: disabled ? null : onPressed,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 52,
              height: 52,
              child: Center(
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.primary,
                        ),
                      )
                    : Opacity(
                        opacity: disabled ? 0.45 : 1,
                        child: child,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vektor logo Google "G" empat warna resmi.
class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.39;
    final strokeWidth = size.width * 0.19;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Merah (atas kiri ke atas kanan)
    canvas.drawArc(
      rect,
      -math.pi * 0.8,
      math.pi * 0.56,
      false,
      arcPaint(AppColors.oauthGoogleRed),
    );
    // Kuning (kiri)
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.45,
      false,
      arcPaint(AppColors.oauthGoogleYellow),
    );
    // Hijau (bawah)
    canvas.drawArc(
      rect,
      math.pi * 0.2,
      math.pi * 0.6,
      false,
      arcPaint(AppColors.oauthGoogleGreen),
    );
    // Biru (kanan)
    canvas.drawArc(
      rect,
      -math.pi * 0.08,
      math.pi * 0.33,
      false,
      arcPaint(AppColors.oauthGoogleBlue),
    );

    // Batang horizontal huruf G
    final barPaint = Paint()
      ..color = AppColors.oauthGoogleBlue
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx - size.width * 0.02,
        center.dy - strokeWidth * 0.45,
        radius + strokeWidth * 0.48,
        strokeWidth * 0.9,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Vektor logo lingkaran biru Facebook dengan huruf "f".
class _FacebookLogoPainter extends CustomPainter {
  const _FacebookLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.48;

    final circlePaint = Paint()
      ..color = AppColors.oauthFacebookBlue
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, circlePaint);

    final letterPaint = Paint()
      ..color = AppColors.oauthFacebookForeground
      ..style = PaintingStyle.fill;

    // Batang vertikal huruf "f"
    final path = Path()
      ..moveTo(size.width * 0.56, size.height * 0.95)
      ..lineTo(size.width * 0.56, size.height * 0.58)
      ..lineTo(size.width * 0.68, size.height * 0.58)
      ..lineTo(size.width * 0.70, size.height * 0.45)
      ..lineTo(size.width * 0.56, size.height * 0.45)
      ..lineTo(size.width * 0.56, size.height * 0.37)
      ..quadraticBezierTo(
        size.width * 0.56,
        size.height * 0.31,
        size.width * 0.63,
        size.height * 0.31,
      )
      ..lineTo(size.width * 0.71, size.height * 0.31)
      ..lineTo(size.width * 0.71, size.height * 0.20)
      ..lineTo(size.width * 0.60, size.height * 0.20)
      ..quadraticBezierTo(
        size.width * 0.44,
        size.height * 0.20,
        size.width * 0.44,
        size.height * 0.36,
      )
      ..lineTo(size.width * 0.44, size.height * 0.45)
      ..lineTo(size.width * 0.34, size.height * 0.45)
      ..lineTo(size.width * 0.34, size.height * 0.58)
      ..lineTo(size.width * 0.44, size.height * 0.58)
      ..lineTo(size.width * 0.44, size.height * 0.95)
      ..close();

    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawPath(path, letterPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
