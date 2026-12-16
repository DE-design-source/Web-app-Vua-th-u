import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_bottom_bar.dart';
import 'package:buildmap/features/dossier/widgets/capture_footer.dart';
import 'package:buildmap/features/dossier/widgets/capture_top_bar.dart';
import 'package:buildmap/features/dossier/widgets/capture_viewfinder.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Bố cục màn chụp: khung ngắm, thanh trên, dòng vị trí và thanh nút dưới.
class CaptureLayout extends StatelessWidget {
  const CaptureLayout({
    super.key,
    required this.controller,
    required this.camera,
    required this.onPick,
    required this.onRetry,
    required this.onClose,
    required this.onShoot,
    required this.onDone,
    this.onAccount,
    this.grid = false,
    this.navBar,
    this.onTab,
  });

  final CaptureController controller;
  final CaptureCamera camera;
  final VoidCallback? onPick;

  /// Có thì khung ngắm báo lỗi mời "Mở máy ảnh" lại (bản web cần người dùng bấm).
  final VoidCallback? onRetry;
  final VoidCallback onClose;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// Nút Tài khoản trên thanh trên; null thì ẩn.
  final VoidCallback? onAccount;

  /// Lưới chia ba trên khung ngắm.
  final bool grid;

  /// Có thì hiện thanh tab dưới: nút giữa là nút chụp, không còn nút Đóng.
  final AppShellBarBuilder? navBar;
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context) => AppCameraFrame(
    bottomBar: switch ((navBar, onTab)) {
      (final bar?, final tab?) => bar(
        captureShutter(controller, camera, onShoot, selected: true),
        tab,
      ),
      _ => null,
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: AppCameraViewport(
            viewfinder: CaptureViewfinder(
              camera: camera,
              onPick: onPick,
              onRetry: onRetry,
              grid: grid,
            ),
            overlays: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: CaptureTopBar(
                  controller: controller,
                  camera: camera,
                  onClose: navBar == null ? onClose : null,
                  onAccount: onAccount,
                ),
              ),
              // Slide 16/12/2026: khung ngắm kéo xuống tới hàng nút (ảnh đã chụp, Xong), hàng nút đè trong khung ngắm.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CaptureFooter(
                      controller: controller,
                      showStamp: camera.ready,
                    ),
                    CaptureBottomBar(
                      controller: controller,
                      camera: camera,
                      onPick: onPick,
                      onShoot: onShoot,
                      onDone: onDone,
                      showShutter: navBar == null,
                      part: CaptureBarPart.actions,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        CaptureBottomBar(
          controller: controller,
          camera: camera,
          onPick: onPick,
          onShoot: onShoot,
          onDone: onDone,
          showShutter: navBar == null,
          part: CaptureBarPart.modes,
        ),
      ],
    ),
  );
}
