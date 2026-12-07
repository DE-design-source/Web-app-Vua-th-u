// FILE SINH TỰ ĐỘNG từ tokens.json bằng build-tokens.mjs. Không sửa tay.
import 'package:material_ui/material_ui.dart';

final class AppColors {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.field,
    required this.text,
    required this.textMuted,
    required this.textSubtle,
    required this.link,
    required this.primary,
    required this.primaryStrong,
    required this.primaryTint,
    required this.onPrimary,
    required this.brand,
    required this.brandSoft,
    required this.brandStrong,
    required this.brandLine,
    required this.onBrand,
    required this.onBrandMuted,
    required this.accent,
    required this.accentTint,
    required this.onAccent,
    required this.warning,
    required this.warningTint,
    required this.danger,
    required this.dangerTint,
    required this.success,
    required this.successTint,
    required this.info,
    required this.infoTint,
    required this.pinMine,
    required this.pinRecent,
    required this.pinStale,
    required this.overlay,
    required this.media,
  });

  static const light = AppColors(
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF7F7F7),
    border: Color(0xFFEBEBEB),
    borderStrong: Color(0xFFDDDDDD),
    field: Color(0xFFB0B0B0),
    text: Color(0xFF222222),
    textMuted: Color(0xFF6A6A6A),
    textSubtle: Color(0xFF8A8A8A),
    link: Color(0xFF222222),
    primary: Color(0xFF1D6FF2),
    primaryStrong: Color(0xFF1554C9),
    primaryTint: Color(0xFFEAF1FE),
    onPrimary: Color(0xFFFFFFFF),
    brand: Color(0xFF002463),
    brandSoft: Color(0xFF003A8C),
    brandStrong: Color(0xFF001A4D),
    brandLine: Color(0x0AFFFFFF),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFC9D3E3),
    accent: Color(0xFFF5B70A),
    accentTint: Color(0xFFFFF8E1),
    onAccent: Color(0xFF002463),
    warning: Color(0xFFB4690E),
    warningTint: Color(0xFFFFF4E5),
    danger: Color(0xFFC13515),
    dangerTint: Color(0xFFFFF0EE),
    success: Color(0xFF008A05),
    successTint: Color(0xFFE8F5E9),
    info: Color(0xFF0B3D91),
    infoTint: Color(0xFFEAF1FE),
    pinMine: Color(0xFF1A56DB),
    pinRecent: Color(0xFFF5B301),
    pinStale: Color(0xFF22C55E),
    overlay: Color(0x73000000),
    media: Color(0xFF000000),
  );

  static const dark = AppColors(
    bg: Color(0xFF0F1115),
    surface: Color(0xFF17191E),
    surfaceAlt: Color(0xFF1E2127),
    border: Color(0xFF2A2D33),
    borderStrong: Color(0xFF353840),
    field: Color(0xFF4A4E57),
    text: Color(0xFFECECEC),
    textMuted: Color(0xFFA3A3A3),
    textSubtle: Color(0xFF7D7D7D),
    link: Color(0xFFECECEC),
    primary: Color(0xFF1D6FF2),
    primaryStrong: Color(0xFF1554C9),
    primaryTint: Color(0xFF14213A),
    onPrimary: Color(0xFFFFFFFF),
    brand: Color(0xFF002463),
    brandSoft: Color(0xFF003A8C),
    brandStrong: Color(0xFF001A4D),
    brandLine: Color(0x0AFFFFFF),
    onBrand: Color(0xFFFFFFFF),
    onBrandMuted: Color(0xFFC9D3E3),
    accent: Color(0xFFF5B70A),
    accentTint: Color(0xFF2E2610),
    onAccent: Color(0xFF002463),
    warning: Color(0xFFF0A64A),
    warningTint: Color(0xFF2E2110),
    danger: Color(0xFFFF8A73),
    dangerTint: Color(0xFF331814),
    success: Color(0xFF4CC96A),
    successTint: Color(0xFF12291A),
    info: Color(0xFF8DB4FF),
    infoTint: Color(0xFF14213A),
    pinMine: Color(0xFF1A56DB),
    pinRecent: Color(0xFFF5B301),
    pinStale: Color(0xFF22C55E),
    overlay: Color(0x99000000),
    media: Color(0xFF000000),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color borderStrong;
  final Color field;
  final Color text;
  final Color textMuted;
  final Color textSubtle;
  final Color link;
  final Color primary;
  final Color primaryStrong;
  final Color primaryTint;
  final Color onPrimary;
  final Color brand;
  final Color brandSoft;
  final Color brandStrong;
  final Color brandLine;
  final Color onBrand;
  final Color onBrandMuted;
  final Color accent;
  final Color accentTint;
  final Color onAccent;
  final Color warning;
  final Color warningTint;
  final Color danger;
  final Color dangerTint;
  final Color success;
  final Color successTint;
  final Color info;
  final Color infoTint;
  final Color pinMine;
  final Color pinRecent;
  final Color pinStale;
  final Color overlay;
  final Color media;
}

abstract final class AppFont {
  static const String family = 'Be Vietnam Pro';
  static const double xs = 12;
  static const double sm = 13;
  static const double md = 14;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 26;
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const double lineTight = 1.25;
  static const double lineNormal = 1.5;
}

abstract final class AppSpace {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s12 = 48;
}

abstract final class AppRadius {
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double full = 999;
}

abstract final class AppShadow {
  static const sm = BoxShadow(
    color: Color(0x14000000),
    offset: Offset(0, 1),
    blurRadius: 2,
  );
  static const lg = BoxShadow(
    color: Color(0x1F000000),
    offset: Offset(0, 6),
    blurRadius: 16,
  );
}

abstract final class AppSize {
  static const double control = 48;
  static const double controlSm = 40;
  static const double header = 56;
  static const double thumb = 84;
  static const double icon = 20;
  static const double iconLg = 40;
  static const double grid = 32;
}

abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
}
