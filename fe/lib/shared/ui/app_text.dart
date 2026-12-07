import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

enum AppTextSize { caption, small, body, large, title, display }

enum AppTone {
  normal,
  muted,
  subtle,
  link,
  onBrand,
  onBrandMuted,
  accent,
  onAccent,
  primary,
  warning,
  danger,
  success,
  info,
}

Color toneColor(BuildContext context, AppTone tone) {
  final c = AppColors.of(context);
  return switch (tone) {
    AppTone.normal => c.text,
    AppTone.muted => c.textMuted,
    AppTone.subtle => c.textSubtle,
    AppTone.link => c.link,
    AppTone.onBrand => c.onBrand,
    AppTone.onBrandMuted => c.onBrandMuted,
    AppTone.accent => c.accent,
    AppTone.onAccent => c.onAccent,
    AppTone.primary => c.primary,
    AppTone.warning => c.warning,
    AppTone.danger => c.danger,
    AppTone.success => c.success,
    AppTone.info => c.info,
  };
}

class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.size = AppTextSize.body,
    this.tone = AppTone.normal,
    this.bold = false,
    this.strong = false,
    this.maxLines,
    this.align,
  });

  final String text;
  final AppTextSize size;
  final AppTone tone;

  /// Đậm 700, cho tiêu đề.
  final bool bold;

  /// Đậm 600, cho nhãn.
  final bool strong;
  final int? maxLines;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    textAlign: align,
    style: TextStyle(
      fontSize: switch (size) {
        AppTextSize.caption => AppFont.xs,
        AppTextSize.small => AppFont.sm,
        AppTextSize.body => AppFont.md,
        AppTextSize.large => AppFont.lg,
        AppTextSize.title => AppFont.xl,
        AppTextSize.display => AppFont.xxl,
      },
      fontWeight: bold
          ? AppFont.bold
          : strong
          ? AppFont.semibold
          : AppFont.regular,
      height: bold || strong ? AppFont.lineTight : AppFont.lineNormal,
      color: toneColor(context, tone),
    ),
  );
}
