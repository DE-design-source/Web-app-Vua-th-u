import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

TextStyle _onMedia(
  BuildContext context, {
  double size = AppFont.md,
  FontWeight weight = AppFont.semibold,
  Color? color,
}) => TextStyle(
  fontFamily: AppFont.family,
  fontSize: size,
  fontWeight: weight,
  height: AppFont.lineTight,
  color: color ?? AppColors.of(context).onBrand,
);

/// Nút tròn nền tối mờ nổi trên khung ngắm, ví dụ "Đóng", đèn flash.
class AppCameraRoundButton extends StatelessWidget {
  const AppCameraRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;

  /// Nói rõ việc của nút, đọc được bằng trình đọc màn hình.
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: c.overlay,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: AppSize.control,
              child: Icon(icon, color: c.onBrand),
            ),
          ),
        ),
      ),
    );
  }
}

/// Viên chữ nền tối mờ có chấm màu, như "• Đang lấy vị trí", "0/5 ảnh".
class AppCameraPill extends StatelessWidget {
  const AppCameraPill(
    this.label, {
    super.key,
    this.dot,
    this.onTap,
    this.hint,
    this.background,
  });

  final String label;
  final Color? dot;

  /// Nền riêng (ví dụ xanh lá khi đã đủ ảnh); không có thì nền mờ tối.
  final Color? background;
  final VoidCallback? onTap;

  /// Việc xảy ra khi chạm, ví dụ "Lấy lại vị trí".
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = dot;
    final pill = Semantics(
      button: onTap != null,
      label: label,
      hint: hint,
      excludeSemantics: true,
      child: Material(
        color: background ?? c.overlay,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.control),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.s2,
                children: [
                  if (color != null)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: color,
                        shape: const CircleBorder(),
                      ),
                      child: const SizedBox.square(dimension: AppSpace.s2),
                    ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _onMedia(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final h = hint;
    return h == null ? pill : Tooltip(message: h, child: pill);
  }
}

/// Dải thông báo bo tròn nền tối mờ trên khung ngắm; chạm để khắc phục.
class AppCameraBanner extends StatelessWidget {
  const AppCameraBanner(this.message, {super.key, this.onTap, this.hint});

  final String message;
  final VoidCallback? onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    liveRegion: true,
    label: message,
    hint: hint,
    excludeSemantics: true,
    child: Material(
      color: AppColors.of(context).overlay,
      borderRadius: BorderRadius.circular(AppRadius.full),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s5,
            vertical: AppSpace.s2,
          ),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: _onMedia(context),
          ),
        ),
      ),
    ),
  );
}

/// ".5", "2", "10"; mức đang chọn thêm "x".
String appCameraZoomText(double level, {bool selected = false}) {
  final text = level < 1
      ? '.${(level * 10).round()}'
      : level == level.roundToDouble()
      ? '${level.round()}'
      : '$level';
  return selected ? '${text}x' : text;
}

/// Cột chọn mức thu phóng dọc, mức lớn ở trên; mức đang chọn chữ vàng.
class AppCameraZoomRail extends StatelessWidget {
  const AppCameraZoomRail({
    super.key,
    required this.levels,
    required this.selected,
    required this.onSelect,
  });

  final List<double> levels;
  final double selected;
  final ValueChanged<double>? onSelect;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final select = onSelect;
    // Mức đang dùng (vd 2.7 khi chụm ngón) hiện ở nút gần nhất phía dưới nó.
    final active = levels.lastWhere(
      (l) => l <= selected + 0.01,
      orElse: () => levels.first,
    );
    return Material(
      color: c.overlay,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final level in levels.reversed)
            Semantics(
              button: true,
              selected: level == active,
              label: 'Thu phóng ${appCameraZoomText(level, selected: true)}',
              excludeSemantics: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: select == null ? null : () => select(level),
                child: SizedBox.square(
                  dimension: AppSize.control,
                  child: Center(
                    child: Text(
                      level == active
                          ? appCameraZoomText(selected, selected: true)
                          : appCameraZoomText(level),
                      style: _onMedia(
                        context,
                        weight: AppFont.bold,
                        color: level == active ? c.accent : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
