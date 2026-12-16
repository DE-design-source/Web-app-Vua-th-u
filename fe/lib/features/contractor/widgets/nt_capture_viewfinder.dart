import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Khung ngắm phủ kín vùng giữa kèm cột thu phóng và lưới căn khung (khi [grid]);
/// không mở được máy ảnh thì mời mở lại (khi có [onRetry]), mở Cài đặt (bị từ chối quyền) hoặc quay lại.
class NtCaptureViewfinder extends StatelessWidget {
  const NtCaptureViewfinder({
    super.key,
    required this.camera,
    required this.onBack,
    this.grid = false,
    this.onRetry,
    this.onSettings,
    this.canOpenSettings = !kIsWeb,
  });

  final CaptureCamera camera;
  final VoidCallback onBack;
  final bool grid;

  /// Bản web: mở lại máy ảnh từ cú chạm để trình duyệt hỏi quyền.
  final VoidCallback? onRetry;

  /// Mở Cài đặt của máy khi bị từ chối quyền máy ảnh.
  final VoidCallback? onSettings;

  /// Web (iPhone Safari) không mở được Cài đặt.
  final bool canOpenSettings;

  /// Lỗi do người dùng từ chối quyền máy ảnh (CaptureCamera báo "Kiểm tra quyền máy ảnh trong Cài đặt").
  static bool deniedPermission(CaptureCamera camera) =>
      !camera.canRetry && camera.error.contains('quyền máy ảnh');

  @override
  Widget build(BuildContext context) {
    final controller = camera.camera;
    if (controller == null) {
      if (camera.error.isEmpty) {
        return const AppLoading(label: 'Đang mở máy ảnh');
      }
      final retry = onRetry;
      final settings = canOpenSettings && deniedPermission(camera)
          ? onSettings
          : null;
      final (label, icon, action) = switch ((retry, settings)) {
        (final r?, _) => ('Mở máy ảnh', AppCameraIcons.shutter, r),
        (null, final s?) => ('Mở Cài đặt', AppIcons.lock, s),
        _ => ('Quay lại', AppCameraIcons.gallery, onBack),
      };
      return AppCameraNotice(
        title: 'Chưa dùng được máy ảnh',
        message: camera.error,
        actionLabel: label,
        icon: icon,
        onAction: action,
      );
    }
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Stack(
      fit: StackFit.expand,
      children: [
        AppCameraPreviewBox(
          aspectRatio: appCameraPreviewRatio(
            controller.value.aspectRatio,
            landscape: landscape,
          ),
          preview: appCameraCover(
            CameraPreview(controller),
            controller.value.aspectRatio,
            landscape: landscape,
          ),
          grid: grid,
          onPinchStart: camera.startPinch,
          onPinch: camera.pinch,
        ),
        if (camera.zoomLevels.length > 1)
          Positioned(
            right: AppSpace.s1,
            // Cầm dọc: chừa viên trạng thái ở trên và dải chữ ở đáy.
            top: landscape ? 0 : AppSpace.s12,
            bottom: landscape ? 0 : AppSize.thumb + AppSpace.s6,
            child: Center(
              child: SingleChildScrollView(
                child: AppCameraZoomRail(
                  levels: camera.zoomLevels,
                  selected: camera.zoom,
                  onSelect: camera.busy ? null : camera.setZoom,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
