import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô tìm nổi trên bản đồ: nền trắng bo tròn, đổ bóng, nút tìm tròn vàng bên phải.
class AppMapSearchBar extends StatelessWidget {
  const AppMapSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSearch,
    this.onBrand = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onSearch;

  /// Ô tìm nằm trên dải xanh đầu trang: nền xanh nhạt, kính lúp bên trái, không có nút Tìm.
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (onBrand) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: c.brandSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: c.brandLine),
        ),
        child: Row(
          children: [
            const SizedBox(width: AppSpace.s4),
            Icon(AppIcons.search, size: AppSize.icon, color: c.onBrandMuted),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Semantics(
                label: hint,
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: onSearch,
                  cursorColor: c.onBrand,
                  style: TextStyle(fontSize: AppFont.md, color: c.onBrand),
                  decoration:
                      InputDecoration.collapsed(
                        hintText: hint,
                        hintStyle: TextStyle(
                          fontSize: AppFont.md,
                          color: c.onBrandMuted,
                        ),
                      ).copyWith(
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s4),
          ],
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadius.full),
        boxShadow: const [AppShadow.lg],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.header),
        child: Row(
          children: [
            const SizedBox(width: AppSpace.s5),
            Expanded(
              child: Semantics(
                label: hint,
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.search,
                  onSubmitted: onSearch,
                  style: TextStyle(fontSize: AppFont.md, color: c.text),
                  decoration:
                      InputDecoration.collapsed(
                        hintText: hint,
                        hintStyle: TextStyle(
                          fontSize: AppFont.md,
                          color: c.textSubtle,
                        ),
                      ).copyWith(
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                ),
              ),
            ),
            _CircleAction(
              icon: AppIcons.search,
              label: 'Tìm',
              background: c.accent,
              foreground: c.onAccent,
              onPressed: () => onSearch(controller.text),
            ),
            const SizedBox(width: AppSpace.s1),
          ],
        ),
      ),
    );
  }
}

/// Nút tròn trắng đổ bóng đặt trên bản đồ, ví dụ "Về vị trí của tôi".
class AppMapRoundButton extends StatelessWidget {
  const AppMapRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Đã bật (vd đã định vị): nền xanh ghim của tôi, icon trắng.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [AppShadow.lg],
      ),
      child: _CircleAction(
        icon: icon,
        label: label,
        background: active ? c.pinMine : c.surface,
        foreground: active ? c.onPrimary : c.text,
        onPressed: onPressed,
        size: AppSize.control,
      ),
    );
  }
}

/// Ghi nguồn bản đồ trên nền trắng mờ ở góc bản đồ.
class AppMapAttribution extends StatelessWidget {
  const AppMapAttribution(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface.withValues(alpha: 0.8),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppRadius.sm),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
        child: AppText(text, size: AppTextSize.caption, tone: AppTone.muted),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
    this.size = AppSize.controlSm,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppSize.control,
            child: Center(
              child: Material(
                color: background,
                shape: const CircleBorder(),
                child: SizedBox.square(
                  dimension: size,
                  child: Icon(icon, color: foreground),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
