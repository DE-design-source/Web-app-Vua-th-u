import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// "02:05"
String captureElapsedText(Duration d) =>
    '${d.inMinutes.toString().padLeft(2, '0')}:'
    '${(d.inSeconds % 60).toString().padLeft(2, '0')}';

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
      padding: const EdgeInsets.all(AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            spacing: AppSpace.s2,
            children: [
              if (onClose case final close?)
                AppCameraRoundButton(
                  icon: AppIcons.close,
                  label: 'Đóng',
                  onPressed: close,
                ),
              if (camera.ready)
                AppCameraRoundButton(
                  icon: flashIcon,
                  label: 'Đèn flash: $flashName. Chạm để đổi',
                  onPressed: camera.recording ? null : camera.cycleFlash,
                ),
              Expanded(
                flex: 3,
                child: Center(
                  child: camera.recording
                      ? AppCameraPill(
                          captureElapsedText(camera.elapsed),
                          dot: c.danger,
                        )
                      : _LocationPill(controller: controller),
                ),
              ),
              Flexible(
                flex: 2,
                child: AppCameraPill(
                  controller.countLabel,
                  background: controller.enough ? c.success : null,
                ),
              ),
              if (onAccount case final open?)
                AppCameraRoundButton(
                  icon: AppIcons.account,
                  label: 'Tài khoản và cài đặt',
                  onPressed: camera.recording ? null : open,
                ),
            ],
          ),
          if (_blocked)
            canOpenSettings
                ? AppCameraBanner(
                    blockedMessage,
                    hint: 'Mở cài đặt máy',
                    onTap: controller.openSettings,
                  )
                : const AppCameraBanner(webBlockedMessage),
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
    final accuracy = position?.accuracy.round() ?? 0;
    final label = position != null
        ? accuracy > 100
              ? 'GPS yếu ±${accuracy}m, ra chỗ thoáng'
              : 'GPS ±${accuracy}m'
        : switch (result.problem) {
            LocationProblem.off => 'Vị trí đang tắt',
            LocationProblem.unavailable => 'Chưa lấy được vị trí',
            _ => 'Chưa cho phép Vị trí',
          };
    return AppCameraPill(
      label,
      dot: position == null || accuracy > 100
          ? c.danger
          : accuracy > 30
          ? c.accent
          : c.success,
      hint: 'Lấy lại vị trí',
      onTap: controller.locate,
    );
  }
}
