import 'package:material_ui/material_ui.dart';

/// Palet warna resmi Rupaka (Light Mode: Warm Paper Gallery, Dark Mode: Warm Obsidian Studio).
/// Seluruh fitur wajib mengakses warna lewat `Theme.of(context)` atau `context.rupakaColors`.
abstract final class AppColors {
  // Light Mode — Warm Paper Gallery
  static const Color lightBackground = Color(0xFFFAF8F5);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF3EFE9);
  static const Color lightBorder = Color(0xFFE7E2DA);
  static const Color lightTextPrimary = Color(0xFF18181B);
  static const Color lightTextSecondary = Color(0xFF52525B);
  static const Color lightPrimary = Color(0xFFC84B31);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSuccess = Color(0xFF1B6B52);
  static const Color lightWarning = Color(0xFFB45309);
  static const Color lightDanger = Color(0xFFB91C1C);
  static const Color lightShimmerBase = Color(0xFFEDE8E0);
  static const Color lightShimmerHighlight = Color(0xFFF9F6F1);

  // Dark Mode — Warm Obsidian Studio
  static const Color darkBackground = Color(0xFF121110);
  static const Color darkSurface = Color(0xFF1C1B19);
  static const Color darkSurfaceVariant = Color(0xFF262421);
  static const Color darkBorder = Color(0xFF322F2B);
  static const Color darkTextPrimary = Color(0xFFF5F3EF);
  static const Color darkTextSecondary = Color(0xFFA8A29E);
  static const Color darkPrimary = Color(0xFFE56B4E);
  static const Color darkOnPrimary = Color(0xFF121110);
  static const Color darkSuccess = Color(0xFF34D399);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkDanger = Color(0xFFF87171);
  static const Color darkShimmerBase = Color(0xFF262421);
  static const Color darkShimmerHighlight = Color(0xFF34312D);

  // Khusus bingkai QRIS agar selalu terbaca scanner walau Dark Mode
  static const Color qrisFrameBackground = Color(0xFFFFFFFF);
  static const Color qrisFrameForeground = Color(0xFF18181B);

  // Warna merek resmi tombol OAuth (Google & Facebook)
  static const Color oauthGoogleBlue = Color(0xFF4285F4);
  static const Color oauthGoogleGreen = Color(0xFF34A853);
  static const Color oauthGoogleYellow = Color(0xFFFBBC05);
  static const Color oauthGoogleRed = Color(0xFFEA4335);
  static const Color oauthFacebookBlue = Color(0xFF1877F2);
  static const Color oauthFacebookForeground = Color(0xFFFFFFFF);

  // Scrim overlay gelap untuk Lightbox & Watermark
  static const Color lightboxBackdrop = Color(0xEB0E0D0C);
  static const Color lightboxForeground = Color(0xFFF5F3EF);
}

/// Token warna semantik yang disuntikkan ke `ThemeData.extensions`.
@immutable
class RupakaColors extends ThemeExtension<RupakaColors> {
  const RupakaColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.qrisSurface,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  static const RupakaColors light = RupakaColors(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceVariant: AppColors.lightSurfaceVariant,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    success: AppColors.lightSuccess,
    warning: AppColors.lightWarning,
    danger: AppColors.lightDanger,
    qrisSurface: AppColors.qrisFrameBackground,
    shimmerBase: AppColors.lightShimmerBase,
    shimmerHighlight: AppColors.lightShimmerHighlight,
  );

  static const RupakaColors dark = RupakaColors(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceVariant: AppColors.darkSurfaceVariant,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    success: AppColors.darkSuccess,
    warning: AppColors.darkWarning,
    danger: AppColors.darkDanger,
    qrisSurface: AppColors.qrisFrameBackground,
    shimmerBase: AppColors.darkShimmerBase,
    shimmerHighlight: AppColors.darkShimmerHighlight,
  );

  final Color background;
  final Color surface;
  final Color surfaceVariant;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color primary;
  final Color onPrimary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color qrisSurface;
  final Color shimmerBase;
  final Color shimmerHighlight;

  @override
  RupakaColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? primary,
    Color? onPrimary,
    Color? success,
    Color? warning,
    Color? danger,
    Color? qrisSurface,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return RupakaColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      qrisSurface: qrisSurface ?? this.qrisSurface,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  RupakaColors lerp(ThemeExtension<RupakaColors>? other, double t) {
    if (other is! RupakaColors) return this;
    return RupakaColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      qrisSurface: Color.lerp(qrisSurface, other.qrisSurface, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}

extension RupakaThemeContext on BuildContext {
  RupakaColors get rupakaColors {
    final ext = Theme.of(this).extension<RupakaColors>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? RupakaColors.dark
        : RupakaColors.light;
  }
}
