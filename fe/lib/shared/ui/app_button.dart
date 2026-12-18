import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

enum AppButtonVariant {
  primary,
  accent,
  brand,
  secondary,
  outline,

  /// Nền trong, viền và chữ xanh đậm: nút phụ đặt trên thẻ vàng.
  onAccent,
  danger,
  ghost,

  /// Nền xanh lá nhạt, chữ xanh lá: việc đã xong (vd "Đã lưu thẩm định").
  success,
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// Rộng hết khung chứa.
  final bool expand;

  /// Nút nhỏ trong thẻ (cao [AppSize.controlSm]), vd "Theo dõi", "Liên hệ".
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (background, foreground, side) = switch (variant) {
      AppButtonVariant.primary => (c.primary, c.onPrimary, BorderSide.none),
      AppButtonVariant.accent => (c.accent, c.onAccent, BorderSide.none),
      AppButtonVariant.brand => (c.brand, c.onBrand, BorderSide.none),
      AppButtonVariant.secondary => (
        c.surface,
        c.text,
        BorderSide(color: c.borderStrong),
      ),
      AppButtonVariant.outline => (
        c.surface,
        c.primary,
        BorderSide(color: c.primary),
      ),
      AppButtonVariant.onAccent => (
        Colors.transparent,
        c.onAccent,
        BorderSide(color: c.onAccent, width: 2),
      ),
      AppButtonVariant.danger => (
        c.surface,
        c.danger,
        BorderSide(color: c.danger),
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        c.textMuted,
        BorderSide.none,
      ),
      AppButtonVariant.success => (
        c.successTint,
        c.success,
        BorderSide(color: c.success),
      ),
    };
    final busy = loading;
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: SizedBox(
        width: expand ? double.infinity : null,
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: background,
            foregroundColor: foreground,
            disabledBackgroundColor: background,
            disabledForegroundColor: foreground,
            minimumSize: compact
                ? const Size(AppSize.controlSm, AppSize.controlSm)
                : const Size(AppSize.control, AppSize.control),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpace.s3 : AppSpace.s4,
            ),
            side: side,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                compact ? AppRadius.full : AppRadius.md,
              ),
            ),
            textStyle: const TextStyle(
              fontFamily: AppFont.family,
              fontSize: AppFont.md,
              fontWeight: AppFont.semibold,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpace.s2,
            children: [
              if (busy)
                SizedBox.square(
                  dimension: AppSize.icon,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                )
              else if (icon != null)
                Icon(icon, size: AppSize.icon),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
    this.large = false,
  });

  final IconData icon;

  /// Nói rõ đối tượng, ví dụ "Xóa ảnh 2".
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final bool large;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: label,
    color: color,
    iconSize: large ? AppSize.iconLg : null,
    padding: large ? EdgeInsets.zero : null,
    icon: Icon(icon),
  );
}

/// Nút nổi của trang, việc chính của CTV (vàng như app Vua Thầu).
class AppFloatingButton extends StatelessWidget {
  const AppFloatingButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return FloatingActionButton.extended(
      onPressed: onPressed,
      backgroundColor: c.accent,
      foregroundColor: c.onAccent,
      icon: Icon(icon),
      label: Text(
        label,
        style: const TextStyle(
          fontFamily: AppFont.family,
          fontWeight: AppFont.semibold,
        ),
      ),
    );
  }
}

/// Nút chữ xanh đậm, như "Xem tất cả", "Ghim trên bản đồ"; vùng chạm tối thiểu 48.
class AppLinkButton extends StatelessWidget {
  const AppLinkButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.large = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: AppSize.control),
            child: SizedBox(
              height: AppSize.control,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: large ? AppFont.lg : AppFont.sm,
                      fontWeight: AppFont.bold,
                      color: onPressed == null ? c.textSubtle : c.link,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
