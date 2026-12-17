import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/rupaka_brand_mark.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Layar pembuka Rupaka: Splash singkat 0,9 detik -> 58% Living Gallery Marquee
/// 2 baris berlawanan arah + 42% panel identitas, slogan, dan CTA Masuk/Daftar.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    this.skipSplash = false,
    this.onStartPressed,
    this.onLoginPressed,
  });

  final bool skipSplash;
  final VoidCallback? onStartPressed;
  final VoidCallback? onLoginPressed;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  static const Duration _splashDuration = Duration(milliseconds: 900);

  late final AnimationController _marqueeController;
  Timer? _splashTimer;
  bool _showSplash = true;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    );

    if (widget.skipSplash) {
      _showSplash = false;
    } else {
      _splashTimer = Timer(_splashDuration, () {
        if (!mounted) return;
        setState(() => _showSplash = false);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      if (_marqueeController.isAnimating) {
        _marqueeController.stop();
      }
      if (_showSplash) {
        _splashTimer?.cancel();
        _showSplash = false;
      }
    } else if (!_marqueeController.isAnimating) {
      _marqueeController.repeat();
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _marqueeController.dispose();
    super.dispose();
  }

  Future<void> _persistWelcomeSeen() async {
    final auth = context.read<AuthProvider?>();
    if (auth != null) {
      await auth.markWelcomeSeen();
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.prefWelcomeSeenKey, true);
    }
  }

  Future<void> _handleStart() async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);
    await _persistWelcomeSeen();
    if (!mounted) return;

    if (widget.onStartPressed != null) {
      widget.onStartPressed!();
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
    );
  }

  Future<void> _handleLogin() async {
    if (_isNavigating) return;
    setState(() => _isNavigating = true);
    await _persistWelcomeSeen();
    if (!mounted) return;

    if (widget.onLoginPressed != null) {
      widget.onLoginPressed!();
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: AnimatedSwitcher(
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _showSplash
            ? const _RupakaSplashView(key: ValueKey('rupaka-splash'))
            : _WelcomeBody(
                key: const ValueKey('rupaka-welcome'),
                controller: _marqueeController,
                disableAnimations: disableAnimations,
                isNavigating: _isNavigating,
                onStartPressed: _handleStart,
                onLoginPressed: _handleLogin,
              ),
      ),
    );
  }
}

class _RupakaSplashView extends StatelessWidget {
  const _RupakaSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const RupakaBrandMark(iconSize: 48, wordmarkSize: 30),
          const SizedBox(height: 12),
          Text(
            AppConstants.appTagline,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeBody extends StatelessWidget {
  const _WelcomeBody({
    super.key,
    required this.controller,
    required this.disableAnimations,
    required this.isNavigating,
    required this.onStartPressed,
    required this.onLoginPressed,
  });

  final AnimationController controller;
  final bool disableAnimations;
  final bool isNavigating;
  final VoidCallback onStartPressed;
  final VoidCallback onLoginPressed;

  static const List<_GalleryShowcaseItem> _topRowItems = [
    _GalleryShowcaseItem(
      title: 'Arsip Wayang Vektor',
      category: 'Ilustrasi',
      license: LicenseType.commercial,
      pattern: _ShowcasePattern.arch,
    ),
    _GalleryShowcaseItem(
      title: 'Kit Editorial Majalah',
      category: 'Template Desain',
      license: LicenseType.personal,
      pattern: _ShowcasePattern.grid,
    ),
    _GalleryShowcaseItem(
      title: 'Senja Pelabuhan Buleleng',
      category: 'Fotografi',
      license: LicenseType.exclusive,
      pattern: _ShowcasePattern.horizon,
    ),
    _GalleryShowcaseItem(
      title: 'Film Hangat Nusantara',
      category: 'Preset',
      license: LicenseType.commercial,
      pattern: _ShowcasePattern.stripes,
    ),
  ];

  static const List<_GalleryShowcaseItem> _bottomRowItems = [
    _GalleryShowcaseItem(
      title: 'Panduan Tipografi Grid',
      category: 'E-Book',
      license: LicenseType.personal,
      pattern: _ShowcasePattern.pages,
    ),
    _GalleryShowcaseItem(
      title: 'Poster Konser Independen',
      category: 'Ilustrasi',
      license: LicenseType.exclusive,
      pattern: _ShowcasePattern.circle,
    ),
    _GalleryShowcaseItem(
      title: 'Dek Presentasi Studio',
      category: 'Template Desain',
      license: LicenseType.commercial,
      pattern: _ShowcasePattern.grid,
    ),
    _GalleryShowcaseItem(
      title: 'Monokrom Arsitektur Bali',
      category: 'Fotografi',
      license: LicenseType.exclusive,
      pattern: _ShowcasePattern.arch,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalHeight = constraints.maxHeight;
        final galleryRatio = totalHeight < 680 ? 0.46 : 0.58;
        final galleryHeight = (totalHeight * galleryRatio).clamp(196.0, 520.0);
        final topPad = totalHeight < 680 ? 16.0 : 32.0;
        final cardHeight =
            ((galleryHeight - topPad - 24) / 2).clamp(80.0, 188.0);
        final cardWidth = (cardHeight * 1.18).clamp(132.0, 210.0);

        return Column(
          children: [
            // 58% atas (adaptif pada layar pendek): 2 baris Living Gallery Marquee berlawanan arah
            SizedBox(
              height: galleryHeight,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: topPad, bottom: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LivingMarqueeRow(
                          items: _topRowItems,
                          controller: controller,
                          reverse: false,
                          disableAnimations: disableAnimations,
                          cardWidth: cardWidth,
                          cardHeight: cardHeight,
                        ),
                        const SizedBox(height: 12),
                        _LivingMarqueeRow(
                          items: _bottomRowItems,
                          controller: controller,
                          reverse: true,
                          disableAnimations: disableAnimations,
                          cardWidth: cardWidth,
                          cardHeight: cardHeight,
                        ),
                      ],
                    ),
                  ),
                  // Gradasi pudar atas
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 64,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              colors.background,
                              colors.background.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Gradasi pudar bawah
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 76,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [
                              colors.background,
                              colors.background.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 42% bawah: Logo Rupaka, slogan, 1 kalimat penjelas, dan 2 aksi
            Expanded(
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const RupakaBrandMark(iconSize: 34, wordmarkSize: 22),
                        const SizedBox(height: 14),
                        Text(
                          AppConstants.appTagline,
                          style: textTheme.headlineMedium?.copyWith(
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          AppConstants.appSubtitle,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isNavigating ? null : onStartPressed,
                            child: isNavigating
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colors.onPrimary,
                                    ),
                                  )
                                : const Text('Mulai Sekarang'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: isNavigating ? null : onLoginPressed,
                            child: Text(
                              'Sudah punya akun? Masuk',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LivingMarqueeRow extends StatelessWidget {
  const _LivingMarqueeRow({
    required this.items,
    required this.controller,
    required this.reverse,
    required this.disableAnimations,
    required this.cardWidth,
    required this.cardHeight,
  });

  final List<_GalleryShowcaseItem> items;
  final AnimationController controller;
  final bool reverse;
  final bool disableAnimations;
  final double cardWidth;
  final double cardHeight;

  @override
  Widget build(BuildContext context) {
    const gap = 12.0;
    final singleSetWidth = items.length * (cardWidth + gap);

    return ClipRect(
      child: SizedBox(
        height: cardHeight,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final progress = disableAnimations ? 0.0 : controller.value;
            final dx = reverse
                ? -singleSetWidth + (progress * singleSetWidth)
                : -(progress * singleSetWidth);

            return OverflowBox(
              alignment: Alignment.centerLeft,
              minWidth: singleSetWidth * 2,
              maxWidth: singleSetWidth * 2,
              child: Transform.translate(
                offset: Offset(dx, 0),
                child: child,
              ),
            );
          },
          child: Row(
            children: [
              for (var loop = 0; loop < 2; loop++)
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(right: gap),
                    child: _GalleryShowcaseTile(
                      item: item,
                      width: cardWidth,
                      height: cardHeight,
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ShowcasePattern { arch, grid, horizon, stripes, pages, circle }

class _GalleryShowcaseItem {
  const _GalleryShowcaseItem({
    required this.title,
    required this.category,
    required this.license,
    required this.pattern,
  });

  final String title;
  final String category;
  final LicenseType license;
  final _ShowcasePattern pattern;
}

class _GalleryShowcaseTile extends StatelessWidget {
  const _GalleryShowcaseTile({
    required this.item,
    required this.width,
    required this.height,
  });

  final _GalleryShowcaseItem item;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;

    final accentColor = switch (item.license) {
      LicenseType.personal => colors.success,
      LicenseType.commercial => colors.primary,
      LicenseType.exclusive => colors.warning,
    };

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: colors.surfaceVariant,
                  child: CustomPaint(
                    painter: _EditorialArtPainter(
                      pattern: item.pattern,
                      accent: accentColor,
                      ink: colors.textPrimary,
                      muted: colors.border,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      item.license.shortLabel,
                      style: textTheme.labelSmall?.copyWith(
                        color: accentColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 1),
                Text(
                  item.category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialArtPainter extends CustomPainter {
  const _EditorialArtPainter({
    required this.pattern,
    required this.accent,
    required this.ink,
    required this.muted,
  });

  final _ShowcasePattern pattern;
  final Color accent;
  final Color ink;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    final accentFill = Paint()..color = accent.withValues(alpha: 0.2);
    final accentSolid = Paint()..color = accent.withValues(alpha: 0.72);
    final inkLine = Paint()
      ..color = ink.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    switch (pattern) {
      case _ShowcasePattern.arch:
        canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            size.width * 0.22,
            size.height * 0.16,
            size.width * 0.78,
            size.height * 1.05,
            topLeft: Radius.circular(size.width * 0.28),
            topRight: Radius.circular(size.width * 0.28),
          ),
          accentFill,
        );
        canvas.drawCircle(
          Offset(size.width * 0.5, size.height * 0.48),
          size.height * 0.15,
          accentSolid,
        );
      case _ShowcasePattern.grid:
        for (var i = 1; i <= 3; i++) {
          final x = size.width * (i / 4);
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), inkLine);
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * 0.16,
              size.height * 0.24,
              size.width * 0.44,
              size.height * 0.46,
            ),
            const Radius.circular(6),
          ),
          accentFill,
        );
        canvas.drawRect(
          Rect.fromLTWH(
            size.width * 0.66,
            size.height * 0.34,
            size.width * 0.18,
            size.height * 0.36,
          ),
          accentSolid,
        );
      case _ShowcasePattern.horizon:
        canvas.drawRect(
          Rect.fromLTWH(0, size.height * 0.56, size.width, size.height * 0.44),
          accentFill,
        );
        canvas.drawCircle(
          Offset(size.width * 0.68, size.height * 0.42),
          size.height * 0.17,
          accentSolid,
        );
        canvas.drawLine(
          Offset(0, size.height * 0.56),
          Offset(size.width, size.height * 0.56),
          inkLine,
        );
      case _ShowcasePattern.stripes:
        for (var i = 0; i < 4; i++) {
          final y = size.height * (0.2 + i * 0.18);
          canvas.drawLine(
            Offset(size.width * 0.14, y),
            Offset(size.width * (0.86 - i * 0.1), y),
            Paint()
              ..color = accent.withValues(alpha: 0.28 + i * 0.14)
              ..strokeWidth = 6
              ..strokeCap = StrokeCap.round,
          );
        }
      case _ShowcasePattern.pages:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * 0.24,
              size.height * 0.18,
              size.width * 0.46,
              size.height * 0.64,
            ),
            const Radius.circular(4),
          ),
          accentFill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              size.width * 0.32,
              size.height * 0.24,
              size.width * 0.44,
              size.height * 0.62,
            ),
            const Radius.circular(4),
          ),
          inkLine,
        );
      case _ShowcasePattern.circle:
        canvas.drawCircle(
          Offset(size.width * 0.36, size.height * 0.52),
          size.height * 0.32,
          accentFill,
        );
        canvas.drawCircle(
          Offset(size.width * 0.62, size.height * 0.46),
          size.height * 0.22,
          inkLine,
        );
        canvas.drawCircle(
          Offset(size.width * 0.62, size.height * 0.46),
          size.height * 0.08,
          accentSolid,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialArtPainter oldDelegate) =>
      oldDelegate.pattern != pattern ||
      oldDelegate.accent != accent ||
      oldDelegate.ink != ink ||
      oldDelegate.muted != muted;
}
