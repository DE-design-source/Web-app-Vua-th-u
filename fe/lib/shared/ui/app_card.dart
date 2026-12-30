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
    this.accent = false,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Viền vàng, nền vàng nhạt như thẻ đang chọn của Vua Thầu.
  final bool selected;
  final bool padded;

  /// Nền vàng đậm, không viền: thẻ việc chính ("Chụp nhật ký hôm nay").
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    final card = Material(
      color: accent
          ? c.accent
          : selected
          ? c.accentTint
          : c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: selected && !accent
            ? BorderSide(color: c.accent, width: 2)
            : BorderSide.none,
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [AppShadow.sm],
      ),
      child: card,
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
    this.outlined = false,
    this.round = false,
    this.badge,
  });

  final IconData icon;

  /// Nền vàng, icon xanh đậm.
  final bool highlighted;

  /// Nền vàng nhạt, icon màu cảnh báo.
  final bool warm;

  /// Không nền, viền và icon xanh đậm: đặt trên thẻ vàng.
  final bool outlined;

  /// Hình tròn thay vì vuông bo góc, như dấu tích vàng đầu trang.
  final bool round;

  /// Icon nhỏ trong chấm tròn xanh đậm ở góc dưới phải, như ổ khóa.
  final IconData? badge;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final box = _box(c);
    final b = badge;
    if (b == null) return box;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        box,
        PositionedDirectional(
          end: -AppSpace.s2,
          bottom: -AppSpace.s2,
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s1),
            decoration: BoxDecoration(
              color: c.brand,
              shape: BoxShape.circle,
              border: Border.all(color: c.surface, width: 2),
            ),
            child: Icon(b, size: AppFont.md, color: c.onBrand),
          ),
        ),
      ],
    );
  }

  Widget _box(AppColors c) {
    return Container(
      width: AppSize.iconLg,
      height: AppSize.iconLg,
      decoration: BoxDecoration(
        color: outlined
            ? null
            : highlighted
            ? c.accent
            : warm
            ? c.accentTint
            : c.primaryTint,
        border: outlined ? Border.all(color: c.onAccent, width: 2) : null,
        borderRadius: BorderRadius.circular(
          round ? AppRadius.full : AppRadius.md,
        ),
      ),
      child: Icon(
        icon,
        size: AppSize.icon,
        color: highlighted || outlined
            ? c.onAccent
            : warm
            ? c.warning
            : c.info,
      ),
    );
  }
}
