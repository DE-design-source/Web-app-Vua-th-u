import 'dart:typed_data';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút chụp tròn lớn nền vàng có vòng viền ngoài; [recording] đổi sang nền đỏ.
class AppCameraShutter extends StatelessWidget {
  const AppCameraShutter({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.recording = false,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool recording;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final foreground = recording ? c.onPrimary : c.onAccent;
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          enabled: onPressed != null && !busy,
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: CircleBorder(
                side: BorderSide(color: c.onBrandMuted, width: AppSpace.s1),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s2),
              child: Material(
                color: recording ? c.danger : c.accent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: busy ? null : onPressed,
                  child: SizedBox.square(
                    dimension: AppSize.header + AppSpace.s1,
                    child: Center(
                      child: busy
                          ? SizedBox.square(
                              dimension: AppSize.icon,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: foreground,
                              ),
                            )
                          : Icon(
                              icon,
                              color: foreground,
                              size: AppSize.icon + AppSpace.s2,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô vuông viền trắng: ảnh gần nhất (nếu có) kèm số ảnh; chạm để chọn ảnh.
class AppCameraThumb extends StatelessWidget {
  const AppCameraThumb({
    super.key,
    required this.label,
    required this.onPressed,
    this.bytes,
    this.count = 0,
  });

  final String label;
  final VoidCallback? onPressed;
  final Uint8List? bytes;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final data = bytes;
    final icon = Icon(AppCameraIcons.gallery, color: c.onBrand);
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          label: label,
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: AppSize.control,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Material(
                    color: c.media,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      side: BorderSide(color: c.onBrand, width: 2),
                    ),
                    child: InkWell(
                      onTap: onPressed,
                      child: data == null
                          ? icon
                          : Image.memory(
                              data,
                              fit: BoxFit.cover,
                              cacheWidth: 200,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => icon,
                            ),
                    ),
                  ),
                ),
                if (count > 0)
                  Positioned(
                    top: -AppSpace.s2,
                    right: -AppSpace.s2,
                    child: Container(
                      height: AppSpace.s6,
                      constraints: const BoxConstraints(minWidth: AppSpace.s6),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: c.accent,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s1,
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontFamily: AppFont.family,
                            fontSize: AppFont.xs,
                            fontWeight: AppFont.bold,
                            color: c.onAccent,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút viên "Xong" nền xanh; mờ khi chưa dùng được.
class AppCameraDoneButton extends StatelessWidget {
  const AppCameraDoneButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: Semantics(
        button: true,
        enabled: onPressed != null && !busy,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: AppColors.light.primary,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: busy ? null : onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpace.s12,
                minWidth: AppSize.thumb,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpace.s2,
                  children: [
                    if (busy)
                      SizedBox.square(
                        dimension: AppFont.lg,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: c.onBrand,
                        ),
                      ),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppFont.family,
                          fontSize: AppFont.lg,
                          fontWeight: AppFont.bold,
                          color: c.onBrand,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
