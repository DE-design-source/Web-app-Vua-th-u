import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_bottom_bar.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_top_bar.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_viewfinder.dart';
import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_camera_flash.dart';
import 'package:material_ui/material_ui.dart';

/// Rời màn chụp khi còn ảnh chưa tải lên: hỏi lại trước. [saved]: ảnh đã nằm trong thư viện ảnh.
Future<bool> confirmNtCaptureDiscard(
  BuildContext context, {
  bool saved = false,
}) => showAppConfirmDialog(
  context,
  title: saved ? 'Không tải lên nhật ký?' : 'Bỏ ảnh vừa chụp?',
  message: saved
      ? 'Ảnh vẫn còn trong máy nhưng không lên hồ sơ năng lực.'
      : 'Ảnh chưa tải lên sẽ mất.',
  confirmLabel: saved ? 'Bỏ qua' : 'Bỏ',
);

/// Màn máy ảnh nền đen: khung ngắm, hàng trên, dải chữ xem trước, thanh chụp.
class NtCaptureCameraView extends StatelessWidget {
  const NtCaptureCameraView({
    super.key,
    required this.controller,
    required this.camera,
    required this.stamping,
    required this.onClose,
    required this.onShoot,
    required this.onDone,
    this.onGallery,
    this.onRetry,
    this.onAccount,
    this.navBar,
    this.onTab,
    this.closable = false,
  });

  final ContractorCaptureController controller;
  final CaptureCamera camera;
  final bool stamping;
  final VoidCallback onClose;
  final VoidCallback onShoot;
  final VoidCallback onDone;

  /// Nút chọn ảnh từ máy; null thì ẩn.
  final VoidCallback? onGallery;
  final VoidCallback? onRetry;
  final VoidCallback? onAccount;

  /// Có thì hiện thanh tab dưới: nút giữa là nút chụp, không còn nút Đóng.
  final AppShellBarBuilder? navBar;
  final ValueChanged<int>? onTab;

  /// Có thanh tab mà vẫn giữ nút Đóng (mở từ trong dự án: Đóng là về lại dự án).
  final bool closable;

  @override
  Widget build(BuildContext context) => AppCameraFrame(
    bottomBar: switch ((navBar, onTab)) {
      (final bar?, final tab?) => bar(
        ntCaptureShutter(
          controller,
          camera,
          onShoot,
          stamping: stamping,
          selected: true,
        ),
        tab,
      ),
      _ => null,
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: AppCameraViewport(
            viewfinder: NtCaptureViewfinder(
              camera: camera,
              onBack: onClose,
              grid: controller.grid,
              onRetry: onRetry,
              onSettings: () => unawaited(controller.openSettings()),
            ),
            overlays: [
              Positioned.fill(
                child: AppCameraFlash(count: camera.shutterCount),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NtCaptureTopBar(
                  controller: controller,
                  camera: camera,
                  onClose: navBar == null || closable ? onClose : null,
                  onAccount: onAccount,
                ),
              ),
              if (camera.ready)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NtCaptureStamp(controller: controller),
                ),
            ],
          ),
        ),
        NtCaptureBottomBar(
          controller: controller,
          camera: camera,
          stamping: stamping,
          onShoot: onShoot,
          onDone: onDone,
          onGallery: onGallery,
          showShutter: navBar == null,
        ),
      ],
    ),
  );
}
