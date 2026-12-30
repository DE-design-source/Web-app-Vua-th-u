import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_shots.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_bar.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút chụp: icon, nhãn và có bấm được không (đang tải, đủ ảnh, ảnh chưa có GPS thì khoá).
AppShellCenter captureShutter(
  CaptureController controller,
  CaptureCamera camera,
  VoidCallback onShoot, {
  bool selected = false,
}) {
  final canShoot =
      camera.ready &&
      !controller.busy &&
      !camera.busy &&
      controller.hasPosition &&
      !controller.full;
  return AppShellCenter(
    label: 'Chụp ảnh',
    icon: AppCameraIcons.shutter,
    onTap: canShoot ? onShoot : null,
    selected: selected,
  );
}

/// Hàng nút đè trong khung ngắm (slide 16/12/2026): ảnh đã chụp, nút chụp, "Xong".
class CaptureBottomBar extends StatelessWidget {
  const CaptureBottomBar({
    super.key,
    required this.controller,
    required this.camera,
    required this.onShoot,
    required this.onDone,
    this.onPick,
    this.showShutter = true,
  });

  final CaptureController controller;
  final CaptureCamera camera;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// Chọn ảnh từ máy; null thì ẩn nút.
  final VoidCallback? onPick;

  /// false: nút chụp nằm ở giữa thanh tab dưới.
  final bool showShutter;

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final idle = !controller.busy && !camera.busy;
    final shutter = captureShutter(controller, camera, onShoot);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s2,
        AppSpace.s5,
        AppSpace.s3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.s2,
                children: [
                  AppCameraThumb(
                    label: 'Xem ảnh đã chụp',
                    bytes: shots.isEmpty ? null : shots.last.bytes,
                    count: shots.length,
                    onPressed: !controller.hasMedia || controller.busy
                        ? null
                        : () =>
                              unawaited(showCaptureShots(context, controller)),
                  ),
                  if (onPick case final pick?)
                    AppCameraRoundButton(
                      icon: AppCameraIcons.pick,
                      label: 'Chọn ảnh từ máy',
                      onPressed: idle && !controller.full ? pick : null,
                    ),
                ],
              ),
            ),
          ),
          if (showShutter)
            AppCameraShutter(
              icon: shutter.icon,
              label: shutter.label,
              busy: camera.busy,
              onPressed: shutter.onTap,
            ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppCameraDoneButton(
                label: controller.uploading
                    ? 'Đang tải ${controller.uploaded}'
                    : controller.hasMedia
                    ? 'Xong · ${shots.length}'
                    : 'Xong',
                busy: controller.busy,
                onPressed: controller.hasMedia && idle ? onDone : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
