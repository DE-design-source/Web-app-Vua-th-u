import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_gallery.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_web_rules.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:material_ui/material_ui.dart';

/// Máy ảnh của màn chụp nhật ký: mở, đóng theo trạng thái app, chụp ảnh in chữ.
mixin NtCaptureCameraHost<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  ContractorCaptureController get capture;
  CaptureCamera get camera;
  bool get isWeb;

  /// Đang lấy vị trí mới, chụp hoặc in chữ lên ảnh: khoá nút chụp.
  bool stamping = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (ntShouldCloseCamera(state, isWeb: isWeb)) {
      unawaited(camera.close());
    } else if (state == AppLifecycleState.resumed) {
      if (!camera.ready) unawaited(camera.open());
      // Có thể đã sang công trình khác, hoặc vừa bật quyền vị trí: luôn lấy lại GPS.
      unawaited(capture.onResumed());
    }
  }

  void showProblem(String message) {
    if (mounted && message.isNotEmpty) showAppError(context, message);
  }

  /// Chọn ảnh có sẵn trong máy.
  Future<void> onGallery() async {
    if (stamping) return;
    setState(() => stamping = true);
    try {
      showProblem(await ntAddGalleryShots(capture));
    } finally {
      if (mounted) setState(() => stamping = false);
    }
  }

  Future<void> onShoot() async {
    if (stamping) return;
    setState(() => stamping = true);
    try {
      await _shoot();
    } on Object {
      showProblem('In giờ, vị trí lên ảnh không được, chụp lại nhé.');
    } finally {
      if (mounted) setState(() => stamping = false);
    }
  }

  Future<void> _shoot() async {
    await capture.ensureFresh();
    if (!mounted) return;
    if (!capture.hasPosition) {
      return showProblem('Chưa lấy được vị trí mới, chờ GPS rồi chụp lại nhé.');
    }
    final shot = await camera.takePicture();
    if (shot == null || !mounted) return;
    final (file, takenAt) = shot;
    final place = capture.place;
    final bytes = await stampAppPhoto(
      await file.readAsBytes(),
      lines: ntStampLinesAt(place, takenAt),
      code: newAppStampCode(),
      brand: capture.stampBrand,
    );
    if (!mounted) return;
    final problem = capture.addShot(
      'nhat-ky-${takenAt.millisecondsSinceEpoch}.jpg',
      bytes,
      takenAt,
      place: place,
    );
    showProblem(problem);
    if (problem.isNotEmpty) return;
    // Lưu vào thư viện chạy nền: không giữ khoá nút chụp tới khi lưu xong.
    unawaited(capture.saveShots().then(showProblem));
  }
}
