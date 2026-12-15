import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_web_rules.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo_stamp.dart';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

/// Máy ảnh của màn chụp nhật ký: mở, đóng theo trạng thái app, chụp ảnh in chữ, quay video.
mixin NtCaptureCameraHost<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  ContractorCaptureController get capture;
  CaptureCamera get camera;
  bool get isWeb;

  /// Đang lấy vị trí mới, chụp hoặc in chữ lên ảnh: khoá nút chụp.
  bool stamping = false;

  /// App rời màn hình lúc đang quay: phần đã quay vẫn giữ, báo khi người dùng quay lại.
  bool _videoKept = false;
  bool _active = true;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (ntShouldCloseCamera(state, isWeb: isWeb)) {
      unawaited(_release());
    } else if (_active) {
      if (!camera.ready) unawaited(camera.open());
      // Có thể đã sang công trình khác, hoặc vừa bật quyền vị trí: luôn lấy lại GPS.
      unawaited(capture.onResumed());
      _tellKept();
    }
  }

  /// Nhả máy ảnh; đang quay thì dừng để giữ phần đã quay (đóng luôn thì mất cả video).
  Future<void> _release() async {
    await releaseNtCamera(camera);
    // Lưu video chưa xong mà người dùng đã quay lại: mở máy ảnh lại.
    if (mounted && _active && !camera.ready) await camera.open();
  }

  Future<void> onVideo(XFile file) async {
    final left = !_active;
    final problem = await addNtCaptureVideo(capture, file);
    if (problem.isNotEmpty) return showProblem(problem);
    if (!left) return;
    _videoKept = true;
    if (_active) _tellKept();
  }

  void _tellKept() {
    if (!_videoKept) return;
    _videoKept = false;
    if (!mounted) return;
    showAppSnackBar(
      context,
      'Đã dừng quay vì rời app. Phần video đã quay vẫn được giữ.',
    );
  }

  void showProblem(String message) {
    if (mounted && message.isNotEmpty) showAppError(context, message);
  }

  Future<void> onShoot() async {
    if (camera.mode == CaptureMode.video) {
      await (camera.recording
          ? camera.stopRecording()
          : camera.startRecording());
      return;
    }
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
    final saved = await capture.saveShots();
    if (saved.isNotEmpty && mounted) showProblem(saved);
  }
}
