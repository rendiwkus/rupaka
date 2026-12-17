import 'package:material_ui/material_ui.dart';

/// Palet warna resmi Rupaka berdasarkan identitas logo:
/// Icon utama `#2F6B3F` (Forest Green), icon sekunder `#7FB77E` (Sage Leaf),
/// dan latar `#FFF6C0` (Botanical Cream).
/// Light Mode: Botanical Cream | Dark Mode: Deep Forest Night.
/// Seluruh fitur wajib mengakses warna lewat `Theme.of(context)` atau `context.rupakaColors`.
abstract final class AppColors {
  // Warna Identitas Merek Rupaka (dari logo resmi)
  static const Color brandForest = Color(0xFF2F6B3F);
  static const Color brandSage = Color(0xFF7FB77E);
  static const Color brandCream = Color(0xFFFFF6C0);

  // Light Mode — Botanical Cream (WCAG AA)
  static const Color lightBackground = Color(0xFFFFF6C0);
  static const Color lightSurface = Color(0xFFFFFDF2);
  static const Color lightSurfaceVariant = Color(0xFFF5EBA8);
  static const Color lightBorder = Color(0xFFE4D88F);
  static const Color lightTextPrimary = Color(0xFF16241B);
  static const Color lightTextSecondary = Color(0xFF465C4E);
  static const Color lightPrimary = Color(0xFF2F6B3F);
  static const Color lightSecondary = Color(0xFF7FB77E);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightSuccess = Color(0xFF2F6B3F);
  static const Color lightWarning = Color(0xFFA15C07);
  static const Color lightDanger = Color(0xFFB91C1C);
  static const Color lightShimmerBase = Color(0xFFEFE49E);
  static const Color lightShimmerHighlight = Color(0xFFFFFBE0);

  // Dark Mode — Deep Forest Night (WCAG AA)
  static const Color darkBackground = Color(0xFF111813);
  static const Color darkSurface = Color(0xFF19241D);
  static const Color darkSurfaceVariant = Color(0xFF233228);
  static const Color darkBorder = Color(0xFF2F4235);
  static const Color darkTextPrimary = Color(0xFFF5F6EC);
  static const Color darkTextSecondary = Color(0xFFA7BBA9);
  static const Color darkPrimary = Color(0xFF7FB77E);
  static const Color darkSecondary = Color(0xFF2F6B3F);
  static const Color darkOnPrimary = Color(0xFF0F1A13);
  static const Color darkSuccess = Color(0xFF7FB77E);
  static const Color darkWarning = Color(0xFFF5C451);
  static const Color darkDanger = Color(0xFFF87171);
  static const Color darkShimmerBase = Color(0xFF233228);
  static const Color darkShimmerHighlight = Color(0xFF304336);

  // Khusus bingkai QRIS agar selalu terbaca scanner walau Dark Mode
  static const Color qrisFrameBackground = Color(0xFFFFFFFF);
  static const Color qrisFrameForeground = Color(0xFF16241B);

  // Warna merek resmi tombol OAuth (Google & Facebook)
  static const Color oauthGoogleBlue = Color(0xFF4285F4);
  static const Color oauthGoogleGreen = Color(0xFF34A853);
  static const Color oauthGoogleYellow = Color(0xFFFBBC05);
  static const Color oauthGoogleRed = Color(0xFFEA4335);
  static const Color oauthFacebookBlue = Color(0xFF1877F2);
  static const Color oauthFacebookForeground = Color(0xFFFFFFFF);

  // Scrim overlay gelap untuk Lightbox & Watermark
  static const Color lightboxBackdrop = Color(0xEB0D1410);
  static const Color lightboxForeground = Color(0xFFF5F6EC);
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
    required this.secondary,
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
    secondary: AppColors.lightSecondary,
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
    secondary: AppColors.darkSecondary,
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
  final Color secondary;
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
    Color? secondary,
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
      secondary: secondary ?? this.secondary,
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
      secondary: Color.lerp(secondary, other.secondary, t)!,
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
