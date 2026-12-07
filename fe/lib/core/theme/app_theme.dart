import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static final ThemeData light = _build(Brightness.light, AppColors.light);
  static final ThemeData dark = _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.primary,
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          onPrimary: c.onPrimary,
          secondary: c.accent,
          onSecondary: c.onAccent,
          surface: c.surface,
          onSurface: c.text,
          error: c.danger,
          outline: c.field,
          outlineVariant: c.border,
        );
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      borderSide: BorderSide(color: color),
    );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      fontFamily: AppFont.family,
      textTheme: ThemeData(
        brightness: brightness,
        fontFamily: AppFont.family,
      ).textTheme.apply(bodyColor: c.text, displayColor: c.text),
      dividerTheme: DividerThemeData(color: c.border),
      appBarTheme: AppBarTheme(
        backgroundColor: c.brand,
        foregroundColor: c.onBrand,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: AppFont.family,
          fontSize: AppFont.lg,
          fontWeight: AppFont.semibold,
          color: c.onBrand,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.accentTint,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: AppFont.family,
            fontSize: AppFont.xs,
            fontWeight: states.contains(WidgetState.selected)
                ? AppFont.semibold
                : AppFont.medium,
            color: states.contains(WidgetState.selected) ? c.text : c.textMuted,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        border: border(c.field),
        enabledBorder: border(c.field),
        focusedBorder: border(c.primary),
        errorBorder: border(c.danger),
        focusedErrorBorder: border(c.danger),
        hintStyle: TextStyle(color: c.textSubtle),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s3,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
