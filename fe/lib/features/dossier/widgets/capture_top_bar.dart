import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// "02:05"
String captureElapsedText(Duration d) =>
    '${d.inMinutes.toString().padLeft(2, '0')}:'
    '${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// "00:45 · còn 02:15": đã quay bao lâu, còn quay được bao lâu.
String captureRecordingText(CaptureCamera camera) =>
    '${captureElapsedText(camera.elapsed)} · còn '
    '${captureElapsedText(camera.remaining)}';

/// Hàng trên nổi trên khung ngắm: Đóng, đèn flash, trạng thái vị trí, số ảnh.
class CaptureTopBar extends StatelessWidget {
  const CaptureTopBar({
    super.key,
    required this.controller,
    required this.camera,
    this.onClose,
    this.onAccount,
    this.canOpenSettings = !kIsWeb,
  });

  final CaptureController controller;
  final CaptureCamera camera;

  /// Nút Đóng; null thì ẩn (màn chụp nằm trong khung có thanh tab).
  final VoidCallback? onClose;

  /// Mở trang tài khoản, cài đặt (khách: mời đăng nhập); null thì ẩn nút.
  final VoidCallback? onAccount;

  /// Web (iPhone Safari) không mở được Cài đặt: dải nhắc hiện hướng dẫn, không bấm được.
  final bool canOpenSettings;

  static const String webBlockedMessage =
      'Ảnh nghiệm thu bắt buộc có vị trí. '
      '$locationWebSettingsHint';

  static const String blockedMessage =
      'Ảnh nghiệm thu bắt buộc có vị trí. '
      'Bật quyền Vị trí cho app trong cài đặt máy.';

  static const String offMessage =
      'Ảnh nghiệm thu bắt buộc có vị trí. '
      'Vị trí (GPS) của máy đang tắt, bật lên rồi quay lại app.';

  static const String noGpsMessage =
      'Chưa lấy được vị trí GPS. Ảnh không có vị trí sẽ không được tính tiền. '
      'Ra chỗ thoáng rồi chạm để thử lại.';

  static const String waitingMessage =
      'Đang lấy vị trí GPS. Có vị trí rồi mới chụp ảnh được.';

  bool get _blocked => switch (controller.location?.problem) {
    LocationProblem.denied ||
    LocationProblem.deniedForever ||
    LocationProblem.off => !controller.locating,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (flashIcon, flashName) = switch (camera.flash) {
      FlashMode.always || FlashMode.torch => (AppCameraIcons.flashOn, 'bật'),
      FlashMode.auto => (AppCameraIcons.flashAuto, 'tự động'),
      FlashMode.off => (AppCameraIcons.flashOff, 'tắt'),
    };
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
                    label: 'Đóng',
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
                        ? AppCameraPill(
                            captureRecordingText(camera),
                            dot: c.danger,
                          )
                        : _LocationPill(controller: controller),
                  ),
                ),
                AppCameraPill(
                  controller.countLabel,
                  background: controller.enough
                      ? AppColors.light.success
                      : null,
                ),
              ],
            ),
          ),
          if (_blocked)
            canOpenSettings
                ? AppCameraBanner(
                    controller.location?.problem == LocationProblem.off
                        ? offMessage
                        : blockedMessage,
                    hint: 'Mở cài đặt máy',
                    onTap: controller.openSettings,
                  )
                : const AppCameraBanner(webBlockedMessage)
          else if (!controller.hasPosition && camera.mode == CaptureMode.photo)
            controller.locating || controller.location == null
                ? const AppCameraBanner(waitingMessage)
                : AppCameraBanner(
                    noGpsMessage,
                    hint: 'Lấy lại vị trí',
                    onTap: controller.locate,
                  )
          else if (controller.checkingLabel.isNotEmpty)
            Center(child: AppCameraPill(controller.checkingLabel, busy: true))
          else if (controller.checkProblem.isNotEmpty)
            Center(child: AppCameraBanner(controller.checkProblem)),
        ],
      ),
    );
  }
}

class _LocationPill extends StatelessWidget {
  const _LocationPill({required this.controller});

  final CaptureController controller;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final result = controller.location;
    final position = result?.position;
    if (controller.locating || result == null) {
      return AppCameraPill('Đang lấy vị trí', dot: c.accent);
    }
    final label = position != null
        ? 'GPS ±${position.accuracy.round()}m'
        : switch (result.problem) {
            LocationProblem.off => 'Vị trí đang tắt',
            LocationProblem.unavailable => 'Chưa lấy được vị trí',
            _ => 'Chưa cho phép Vị trí',
          };
    return AppCameraPill(
      label,
      dot: position != null ? c.success : c.danger,
      hint: 'Lấy lại vị trí',
      onTap: controller.locate,
    );
  }
}
