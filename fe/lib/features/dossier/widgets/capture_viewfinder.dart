import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_camera_icons.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Khung ngắm phủ kín vùng giữa kèm cột thu phóng; không mở được máy ảnh thì mời chọn ảnh từ máy.
class CaptureViewfinder extends StatelessWidget {
  const CaptureViewfinder({
    super.key,
    required this.camera,
    required this.onPick,
    this.onRetry,
    this.grid = false,
  });

  final CaptureCamera camera;
  final VoidCallback? onPick;

  /// Có thì nút trên báo lỗi là "Mở máy ảnh" (web cần người dùng bấm mới xin quyền).
  final VoidCallback? onRetry;

  /// Lưới chia ba để chụp thẳng, cân.
  final bool grid;

  @override
  Widget build(BuildContext context) {
    final controller = camera.camera;
    if (controller == null) {
      if (camera.error.isEmpty) {
        return const AppLoading(label: 'Đang mở máy ảnh');
      }
      final retry = onRetry;
      if (retry != null) {
        return AppCameraNotice(
          title: 'Chưa dùng được máy ảnh',
          message: camera.error,
          actionLabel: 'Mở máy ảnh',
          icon: AppCameraIcons.shutter,
          onAction: retry,
        );
      }
      return AppCameraNotice(
        title: 'Chưa dùng được máy ảnh',
        message: camera.error,
        actionLabel: 'Chọn ảnh từ máy',
        onAction: onPick,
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
            // Cầm dọc: chừa viên trạng thái ở trên, dải chữ và hàng nút (ảnh đã chụp, Xong) ở đáy.
            top: landscape ? 0 : AppSpace.s12,
            bottom: landscape ? 0 : AppSize.thumb * 2 + AppSpace.s6,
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
