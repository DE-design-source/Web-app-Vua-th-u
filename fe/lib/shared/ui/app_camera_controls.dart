import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

export 'package:buildmap/shared/ui/app_camera_zoom_rail.dart';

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
/// [compact]: vòng tròn nhỏ 40 cho hàng nút trên cùng, vùng chạm vẫn 48.
class AppCameraRoundButton extends StatelessWidget {
  const AppCameraRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.compact = false,
    this.plain = false,
    this.color,
  });

  final IconData icon;

  /// Nói rõ việc của nút, đọc được bằng trình đọc màn hình.
  final String label;
  final VoidCallback? onPressed;
  final bool compact;

  /// Không có nền tròn, icon lớn hơn một chút (chỉ dùng kèm [compact]).
  final bool plain;

  /// Màu icon; mặc định trắng.
  final Color? color;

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
        child: compact
            ? InkResponse(
                onTap: onPressed,
                radius: AppSpace.s6,
                child: SizedBox.square(
                  dimension: AppSpace.s12,
                  child: Center(
                    child: Container(
                      width: AppSize.controlSm,
                      height: AppSize.controlSm,
                      decoration: BoxDecoration(
                        color: plain ? null : c.overlay,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        color: color ?? c.onBrand,
                        size: plain ? AppSpace.s6 : AppSize.icon,
                      ),
                    ),
                  ),
                ),
              )
            : Material(
                color: c.overlay,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onPressed,
                  child: SizedBox.square(
                    dimension: AppSize.control,
                    child: Icon(icon, color: color ?? c.onBrand),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Viên chữ nhỏ nền tối mờ có chấm màu, như "• Đang lấy vị trí", "0/5 ảnh"; [busy] hiện vòng xoay vàng thay chấm.
class AppCameraPill extends StatelessWidget {
  const AppCameraPill(
    this.label, {
    super.key,
    this.dot,
    this.onTap,
    this.hint,
    this.background,
    this.busy = false,
  });

  final String label;
  final Color? dot;

  /// Nền riêng (ví dụ xanh lá khi đã đủ ảnh); không có thì nền mờ tối.
  final Color? background;
  final bool busy;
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
            constraints: const BoxConstraints(minHeight: AppSpace.s8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.s2,
                children: [
                  if (busy)
                    SizedBox.square(
                      dimension: AppSpace.s3,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: c.accent,
                      ),
                    )
                  else if (color != null)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: color,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: color.withValues(alpha: 0.35),
                            width: AppSpace.s1 / 2,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                      ),
                      child: const SizedBox.square(dimension: AppSpace.s2),
                    ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _onMedia(context, size: AppFont.xs),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Viên cao 32 nhưng vùng chạm vẫn 48.
    final target = onTap == null
        ? pill
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            excludeFromSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
              child: pill,
            ),
          );
    final h = hint;
    return h == null ? target : Tooltip(message: h, child: target);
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
