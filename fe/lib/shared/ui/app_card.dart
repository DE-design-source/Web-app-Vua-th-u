import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.padded = true,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Viền vàng, nền vàng nhạt như thẻ đang chọn của Vua Thầu.
  final bool selected;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    return Material(
      color: selected ? c.accentTint : c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? c.accent : c.border,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padded ? const EdgeInsets.all(AppSpace.s4) : EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null)
                Row(
                  children: [
                    Expanded(
                      child: AppText(
                        title!,
                        size: AppTextSize.large,
                        strong: true,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Ô vuông bo góc chứa icon.
class AppIconBox extends StatelessWidget {
  const AppIconBox(
    this.icon, {
    super.key,
    this.highlighted = false,
    this.warm = false,
  });

  final IconData icon;

  /// Nền vàng, icon xanh đậm.
  final bool highlighted;

  /// Nền vàng nhạt, icon màu cảnh báo.
  final bool warm;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      width: AppSize.iconLg,
      height: AppSize.iconLg,
      decoration: BoxDecoration(
        color: highlighted
            ? c.accent
            : warm
            ? c.accentTint
            : c.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(
        icon,
        size: AppSize.icon,
        color: highlighted
            ? c.onAccent
            : warm
            ? c.warning
            : c.info,
      ),
    );
  }
}
