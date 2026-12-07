import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_grid.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Khung ngắm phủ kín vùng giữa kèm cột thu phóng và lưới căn khung (khi [grid]);
/// không mở được máy ảnh thì mời mở lại (khi có [onRetry]) hoặc quay lại.
class NtCaptureViewfinder extends StatelessWidget {
  const NtCaptureViewfinder({
    super.key,
    required this.camera,
    required this.onBack,
    this.grid = false,
    this.onRetry,
  });

  final CaptureCamera camera;
  final VoidCallback onBack;
  final bool grid;

  /// Bản web: mở lại máy ảnh từ cú chạm để trình duyệt hỏi quyền.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final controller = camera.camera;
    if (controller == null) {
      if (camera.error.isEmpty) {
        return const AppLoading(label: 'Đang mở máy ảnh');
      }
      final retry = onRetry;
      return AppCameraNotice(
        title: 'Chưa dùng được máy ảnh',
        message: camera.error,
        actionLabel: retry == null ? 'Quay lại' : 'Mở máy ảnh',
        icon: retry == null ? AppCameraIcons.gallery : AppCameraIcons.shutter,
        onAction: retry ?? onBack,
      );
    }
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final ratio = controller.value.aspectRatio;
    const base = AppSize.thumb;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: landscape ? base * ratio : base,
              height: landscape ? base : base * ratio,
              child: CameraPreview(controller),
            ),
          ),
        ),
        if (grid) const AppCameraGrid(),
        if (camera.zoomLevels.length > 1)
          Positioned(
            right: AppSpace.s2,
            top: 0,
            bottom: 0,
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
