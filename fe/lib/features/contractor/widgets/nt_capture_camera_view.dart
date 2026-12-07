import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_bottom_bar.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_top_bar.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_viewfinder.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:material_ui/material_ui.dart';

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
    this.onRetry,
  });

  final ContractorCaptureController controller;
  final CaptureCamera camera;
  final bool stamping;
  final VoidCallback onClose;
  final VoidCallback onShoot;
  final VoidCallback onDone;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => AppCameraFrame(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: NtCaptureViewfinder(
                  camera: camera,
                  onBack: onClose,
                  grid: controller.grid,
                  onRetry: onRetry,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NtCaptureTopBar(
                  controller: controller,
                  camera: camera,
                  onClose: onClose,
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
        ),
      ],
    ),
  );
}
