import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

enum AppButtonVariant { primary, accent, brand, secondary, danger, ghost }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool loading;

  /// Rộng hết khung chứa.
  final bool expand;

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
    };
    final busy = loading;
    final gradient = variant == AppButtonVariant.primary
        ? LinearGradient(colors: [c.primary, c.primaryStrong])
        : null;
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: Container(
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: gradient == null ? background : Colors.transparent,
            foregroundColor: foreground,
            disabledBackgroundColor: gradient == null
                ? background
                : Colors.transparent,
            disabledForegroundColor: foreground,
            minimumSize: const Size(AppSize.control, AppSize.control),
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
            side: side,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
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

/// Nút chữ gạch chân, như "Sửa", "Đăng xuất"; vùng chạm tối thiểu 48.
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
                      fontWeight: large ? AppFont.bold : AppFont.semibold,
                      color: onPressed == null ? c.textSubtle : c.text,
                      decoration: TextDecoration.underline,
                      decorationColor: c.text,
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
