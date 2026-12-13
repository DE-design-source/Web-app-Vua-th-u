import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_bar.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:material_ui/material_ui.dart';

/// Nút chụp / quay video: icon, nhãn và có bấm được không (chưa có GPS, đủ ảnh thì khoá).
AppShellCenter ntCaptureShutter(
  ContractorCaptureController controller,
  CaptureCamera camera,
  VoidCallback onShoot, {
  required bool stamping,
  bool selected = false,
}) {
  final video = camera.mode == CaptureMode.video;
  final idle = !controller.uploading && !camera.busy && !stamping;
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

/// Thanh dưới nền đen: ảnh vừa chụp (mở màn xác nhận), nút chụp/quay, "Xong"; dưới là chế độ Ảnh/Video.
class NtCaptureBottomBar extends StatelessWidget {
  const NtCaptureBottomBar({
    super.key,
    required this.controller,
    required this.camera,
    required this.stamping,
    required this.onShoot,
    required this.onDone,
    this.showShutter = true,
  });

  final ContractorCaptureController controller;
  final CaptureCamera camera;

  /// Đang in chữ lên ảnh vừa chụp.
  final bool stamping;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// false: nút chụp nằm ở giữa thanh tab dưới.
  final bool showShutter;

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final video = camera.mode == CaptureMode.video;
    final idle = !controller.uploading && !camera.busy && !stamping;
    final shutter = ntCaptureShutter(
      controller,
      camera,
      onShoot,
      stamping: stamping,
    );
    final done = controller.hasMedia && idle && !camera.recording
        ? onDone
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s4,
        AppSpace.s5,
        AppSpace.s2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppCameraThumb(
                    label: shots.isEmpty
                        ? 'Chưa có ảnh'
                        : 'Xem ${shots.length} ảnh vừa chụp',
                    bytes: shots.isEmpty ? null : shots.last.bytes,
                    count: shots.length,
                    onPressed: shots.isEmpty ? null : done,
                  ),
                ),
              ),
              if (showShutter)
                AppCameraShutter(
                  icon: shutter.icon,
                  label: shutter.label,
                  recording: camera.recording,
                  busy: camera.busy || stamping,
                  onPressed: shutter.onTap,
                ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppCameraDoneButton(
                    label: controller.hasMedia
                        ? 'Xong · ${shots.length + controller.videos.length}'
                        : 'Xong',
                    busy: false,
                    onPressed: done,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s2),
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
