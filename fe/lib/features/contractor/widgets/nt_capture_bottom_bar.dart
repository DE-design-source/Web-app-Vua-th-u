import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_bar.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút chụp: icon, nhãn và có bấm được không (chưa có GPS, đủ ảnh thì khoá).
AppShellCenter ntCaptureShutter(
  ContractorCaptureController controller,
  CaptureCamera camera,
  VoidCallback onShoot, {
  required bool stamping,
  bool selected = false,
}) {
  final canShoot =
      camera.ready &&
      !controller.uploading &&
      !camera.busy &&
      !stamping &&
      controller.hasPosition &&
      !controller.full;
  return AppShellCenter(
    label: 'Chụp ảnh',
    icon: AppCameraIcons.shutter,
    onTap: canShoot ? onShoot : null,
    selected: selected,
  );
}

/// Thanh dưới nền đen: ảnh vừa chụp (mở màn xác nhận), nút chụp, "Xong".
class NtCaptureBottomBar extends StatelessWidget {
  const NtCaptureBottomBar({
    super.key,
    required this.controller,
    required this.camera,
    required this.stamping,
    required this.onShoot,
    required this.onDone,
    this.onGallery,
    this.showShutter = true,
  });

  final ContractorCaptureController controller;
  final CaptureCamera camera;

  /// Đang in chữ lên ảnh vừa chụp.
  final bool stamping;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// Chọn ảnh từ máy; null thì ẩn nút.
  final VoidCallback? onGallery;

  /// false: nút chụp nằm ở giữa thanh tab dưới.
  final bool showShutter;

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final idle = !controller.uploading && !camera.busy && !stamping;
    final shutter = ntCaptureShutter(
      controller,
      camera,
      onShoot,
      stamping: stamping,
    );
    final done = controller.hasMedia && idle ? onDone : null;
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpace.s2,
                    children: [
                      AppCameraThumb(
                        label: shots.isEmpty
                            ? 'Chưa có ảnh'
                            : 'Xem ${shots.length} ảnh vừa chụp',
                        bytes: shots.isEmpty ? null : shots.last.bytes,
                        count: shots.length,
                        onPressed: shots.isEmpty ? null : done,
                      ),
                      if (onGallery case final pick?)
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
                  busy: camera.busy || stamping,
                  onPressed: shutter.onTap,
                ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: AppCameraDoneButton(
                    label: controller.hasMedia
                        ? 'Xong · ${shots.length}'
                        : 'Xong',
                    busy: false,
                    onPressed: done,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
