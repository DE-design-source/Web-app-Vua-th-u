import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:material_ui/material_ui.dart';

TextStyle _onMedia(
  BuildContext context, {
  double size = AppFont.md,
  FontWeight weight = AppFont.regular,
  Color? color,
}) {
  final c = AppColors.of(context);
  return TextStyle(
    fontFamily: AppFont.family,
    fontSize: size,
    fontWeight: weight,
    height: AppFont.lineTight,
    color: color ?? c.onBrand,
    shadows: [Shadow(color: c.overlay, blurRadius: AppSpace.s1)],
  );
}

/// Chữ "Ảnh" / "Video" dưới nút chụp; mục đang chọn màu vàng kèm chấm nhỏ.
class AppCameraModeSwitch extends StatelessWidget {
  const AppCameraModeSwitch({
    super.key,
    required this.modes,
    required this.selected,
    required this.onSelect,
  });

  final List<String> modes;
  final int selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final select = onSelect;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, mode) in modes.indexed)
          Semantics(
            button: true,
            selected: i == selected,
            label: 'Chế độ $mode',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: select == null || i == selected ? null : () => select(i),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSize.control,
                  minHeight: AppSize.control,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: AppSpace.s1,
                    children: [
                      Text(
                        mode,
                        style: _onMedia(
                          context,
                          size: AppFont.lg,
                          weight: AppFont.bold,
                          color: i == selected ? c.accent : null,
                        ),
                      ),
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: i == selected ? c.accent : null,
                          shape: const CircleBorder(),
                        ),
                        child: const SizedBox.square(dimension: AppSpace.s1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Lớp chữ góc dưới trái khung ngắm: vạch dọc vàng và các dòng thời gian, vị trí.
class AppCameraStamp extends StatelessWidget {
  const AppCameraStamp({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        left: BorderSide(
          color: AppColors.of(context).accent,
          width: AppSpace.s1 - 1,
        ),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.only(left: AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s2,
        children: [
          for (final line in lines)
            Text(line, style: _onMedia(context, size: AppFont.lg)),
        ],
      ),
    ),
  );
}

/// Logo Vua Thầu kèm chữ nhỏ "100% Chân thực" ở góc khung ngắm.
class AppCameraBrandMark extends StatelessWidget {
  const AppCameraBrandMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Vua Thầu, 100% Chân thực',
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.s1,
      children: [
        Image.asset('assets/images/logo_vuathau.png', height: AppSize.icon),
        Text('100% Chân thực', style: _onMedia(context, size: AppFont.xs)),
      ],
    ),
  );
}

/// Ô video chờ tải trong dải ảnh; chạm để bỏ.
class AppCameraVideoTile extends StatelessWidget {
  const AppCameraVideoTile({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: c.overlay,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            side: BorderSide(color: c.onBrandMuted),
          ),
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.s1,
              children: [
                Icon(AppCameraIcons.video, color: c.onBrand),
                Text(label, style: _onMedia(context, size: AppFont.xs)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Báo không dùng được máy ảnh trên nền đen, kèm việc làm thay (chọn ảnh từ máy).
class AppCameraNotice extends StatelessWidget {
  const AppCameraNotice({
    super.key,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.icon,
  });

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  /// Icon của nút; mặc định là icon chọn ảnh từ máy.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.s8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s3,
        children: [
          Icon(
            AppCameraIcons.shutter,
            size: AppSize.iconLg,
            color: AppColors.of(context).onBrandMuted,
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: _onMedia(context, size: AppFont.lg, weight: AppFont.bold),
          ),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _onMedia(context, color: AppColors.of(context).onBrandMuted),
          ),
          AppButton(
            label: actionLabel,
            icon: icon ?? AppCameraIcons.gallery,
            variant: AppButtonVariant.accent,
            expand: false,
            onPressed: onAction,
          ),
        ],
      ),
    ),
  );
}
