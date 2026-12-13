import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// "02:05"
String ntElapsedText(Duration d) =>
    '${d.inMinutes.toString().padLeft(2, '0')}:'
    '${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// "00:45 · còn 02:15": đã quay bao lâu, còn quay được bao lâu.
String ntRecordingText(CaptureCamera camera) =>
    '${ntElapsedText(camera.elapsed)} · còn ${ntElapsedText(camera.remaining)}';

/// Hàng trên nổi trên khung ngắm: Đóng, đèn flash, GPS, số ảnh; dưới là lời nhắc.
class NtCaptureTopBar extends StatelessWidget {
  const NtCaptureTopBar({
    super.key,
    required this.controller,
    required this.camera,
    this.onClose,
    this.onAccount,
    this.canOpenSettings = !kIsWeb,
  });

  final ContractorCaptureController controller;
  final CaptureCamera camera;

  /// Nút Đóng; null thì ẩn (màn chụp nằm trong khung có thanh tab).
  final VoidCallback? onClose;

  /// Nút Tài khoản và cài đặt; null thì ẩn.
  final VoidCallback? onAccount;

  /// Web (iPhone Safari) không mở được Cài đặt: dải nhắc hiện hướng dẫn, không bấm được.
  final bool canOpenSettings;

  static const String webBlockedMessage =
      'Ảnh nhật ký cần vị trí công trình. '
      '$locationWebSettingsHint';

  static const String blockedMessage =
      'Ảnh nhật ký cần vị trí công trình. '
      'Bật quyền Vị trí cho app trong cài đặt máy.';

  static const String noGpsMessage =
      'Chưa lấy được vị trí GPS nên chưa chụp ảnh nhật ký được. '
      'Ra chỗ thoáng rồi chạm để thử lại.';

  bool get _noGps =>
      controller.location?.problem == LocationProblem.unavailable &&
      !controller.locating &&
      camera.mode == CaptureMode.photo;

  bool get _blocked => switch (controller.location?.problem) {
    LocationProblem.denied ||
    LocationProblem.deniedForever ||
    LocationProblem.off => !controller.locating,
    _ => false,
  };

  String get _hint {
    if (!controller.hasPosition) return 'Đang chờ GPS để in vị trí lên ảnh.';
    if (controller.hasMedia) return 'Bấm Xong để xác nhận nhật ký rồi tải lên.';
    final name = controller.targetName;
    return name.isNotEmpty
        ? 'Nhật ký $name: chụp ảnh / quay video việc làm hôm nay.'
        : 'Chụp ảnh / quay video việc làm hôm nay, chọn dự án sau.';
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (flashIcon, flashName) = switch (camera.flash) {
      FlashMode.always || FlashMode.torch => (AppCameraIcons.flashOn, 'bật'),
      FlashMode.auto => (AppCameraIcons.flashAuto, 'tự động'),
      FlashMode.off => (AppCameraIcons.flashOff, 'tắt'),
    };
    final count = [
      '${controller.shots.length} ảnh',
      if (controller.videos.isNotEmpty) '${controller.videos.length} video',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(left: AppSpace.s2, right: AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          SizedBox(
            height: appCameraBandHeight,
            child: Row(
              children: [
                if (onClose case final close?)
                  AppCameraRoundButton(
                    icon: AppIcons.close,
                    label: 'Đóng máy ảnh',
                    compact: true,
                    onPressed: close,
                  ),
                if (onAccount case final open?)
                  AppCameraRoundButton(
                    icon: AppCameraIcons.account,
                    compact: true,
                    plain: true,
                    label: 'Tài khoản và cài đặt',
                    onPressed: camera.recording ? null : open,
                  ),
                if (camera.ready)
                  AppCameraRoundButton(
                    icon: flashIcon,
                    compact: true,
                    color: camera.flash == FlashMode.off
                        ? c.onBrandMuted
                        : c.accent,
                    label: 'Đèn flash: $flashName. Chạm để đổi',
                    onPressed: camera.recording ? null : camera.cycleFlash,
                  ),
                Expanded(
                  child: Center(
                    child: camera.recording
                        ? AppCameraPill(ntRecordingText(camera), dot: c.danger)
                        : _GpsPill(controller: controller),
                  ),
                ),
                AppCameraPill(
                  count,
                  background: controller.hasMedia
                      ? AppColors.light.success
                      : null,
                ),
              ],
            ),
          ),
          if (_blocked)
            canOpenSettings
                ? AppCameraBanner(
                    blockedMessage,
                    hint: 'Mở cài đặt máy',
                    onTap: controller.openSettings,
                  )
                : const AppCameraBanner(webBlockedMessage)
          else if (_noGps)
            AppCameraBanner(
              noGpsMessage,
              hint: 'Lấy lại vị trí',
              onTap: controller.locate,
            )
          else if (camera.ready)
            Center(child: AppCameraPill(_hint)),
        ],
      ),
    );
  }
}

class _GpsPill extends StatelessWidget {
  const _GpsPill({required this.controller});

  final ContractorCaptureController controller;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final result = controller.location;
    final position = result?.position;
    if (controller.locating || result == null) {
      return AppCameraPill('Đang tìm GPS…', dot: c.accent);
    }
    if (position == null) {
      return AppCameraPill(
        result.message,
        dot: c.danger,
        hint: 'Lấy lại vị trí',
        onTap: controller.locate,
      );
    }
    final acc = position.accuracy.round();
    final (dot, label) = acc <= 30
        ? (c.success, 'GPS ±${acc}m')
        : acc <= 100
        ? (c.accent, 'GPS ±${acc}m')
        : (c.danger, 'GPS yếu ±${acc}m, ra chỗ thoáng');
    return AppCameraPill(
      label,
      dot: dot,
      hint: 'Lấy lại vị trí',
      onTap: controller.locate,
    );
  }
}
