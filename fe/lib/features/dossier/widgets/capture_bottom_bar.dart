import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/dossier/widgets/capture_shots.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_bar.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:material_ui/material_ui.dart';

/// Nút chụp / quay video: icon, nhãn và có bấm được không
/// (đang tải, đủ ảnh, ảnh chưa có GPS thì khoá).
AppShellCenter captureShutter(
  CaptureController controller,
  CaptureCamera camera,
  VoidCallback onShoot, {
  bool selected = false,
}) {
  final video = camera.mode == CaptureMode.video;
  final idle = !controller.busy && !camera.busy;
  final canShoot =
      camera.ready &&
      idle &&
      (video
          ? camera.recording || !controller.videosFull
          : controller.hasPosition && !controller.full);
  final (icon, label) = video
      ? camera.recording
            ? (AppCameraIcons.stop, 'Dừng quay')
            : (AppCameraIcons.record, 'Quay video')
      : (AppCameraIcons.shutter, 'Chụp ảnh');
  return AppShellCenter(
    label: label,
    icon: icon,
    onTap: canShoot ? onShoot : null,
    selected: selected,
  );
}

/// Phần nào của thanh dưới: cả thanh, chỉ hàng nút (nằm đè trong khung ngắm), chỉ chế độ Ảnh/Video.
enum CaptureBarPart { all, actions, modes }

/// Thanh dưới nền đen: ảnh đã chụp (chưa có thì chọn ảnh từ máy), nút chụp/quay, "Xong"; dưới là chế độ Ảnh/Video.
class CaptureBottomBar extends StatelessWidget {
  const CaptureBottomBar({
    super.key,
    required this.controller,
    required this.camera,
    required this.onPick,
    required this.onShoot,
    required this.onDone,
    this.showShutter = true,
    this.part = CaptureBarPart.all,
  });

  /// Màn chụp CTV (slide 16/12/2026): hàng nút đè trong khung ngắm cho khung ngắm to, Ảnh/Video nằm dưới.
  final CaptureBarPart part;

  final CaptureController controller;
  final CaptureCamera camera;
  final VoidCallback? onPick;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// false: nút chụp nằm ở giữa thanh tab dưới.
  final bool showShutter;

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final video = camera.mode == CaptureMode.video;
    final idle = !controller.busy && !camera.busy;
    final shutter = captureShutter(controller, camera, onShoot);
    final actions = part != CaptureBarPart.modes;
    final modes = part != CaptureBarPart.actions;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.s5,
        part == CaptureBarPart.all ? AppSpace.s4 : AppSpace.s2,
        AppSpace.s5,
        part == CaptureBarPart.actions ? AppSpace.s3 : AppSpace.s2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (actions)
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppCameraThumb(
                      label: controller.hasMedia
                          ? 'Xem ảnh, video đã chụp'
                          : 'Chọn ảnh từ máy',
                      bytes: shots.isEmpty ? null : shots.last.bytes,
                      count: shots.length + controller.videos.length,
                      onPressed: !controller.hasMedia
                          ? onPick
                          : controller.busy
                          ? null
                          : () => unawaited(
                              showCaptureShots(context, controller, onPick),
                            ),
                    ),
                  ),
                ),
                if (showShutter)
                  AppCameraShutter(
                    icon: shutter.icon,
                    label: shutter.label,
                    recording: camera.recording,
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
                          ? 'Xong · ${shots.length + controller.videos.length}'
                          : 'Xong',
                      busy: controller.busy,
                      onPressed:
                          controller.hasMedia && idle && !camera.recording
                          ? onDone
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          if (actions && modes) const SizedBox(height: AppSpace.s2),
          if (modes)
            AppCameraModeSwitch(
              modes: const ['Ảnh', 'Video'],
              selected: video ? 1 : 0,
              onSelect: camera.recording || !idle
                  ? null
                  : (i) => camera.setMode(
                      i == 1 ? CaptureMode.video : CaptureMode.photo,
                    ),
            ),
        ],
      ),
    );
  }
}
