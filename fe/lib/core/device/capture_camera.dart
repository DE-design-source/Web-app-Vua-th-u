import 'dart:async';

import 'package:buildmap/core/device/capture_camera_controller.dart';
import 'package:buildmap/core/device/capture_flash.dart';
import 'package:buildmap/core/device/capture_watch.dart';
import 'package:buildmap/core/device/capture_zoom.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

export 'package:buildmap/core/device/capture_camera_controller.dart';
export 'package:buildmap/core/device/capture_watch.dart';

/// Máy ảnh của màn chụp: mở/đóng, flash, thu phóng, chụp ảnh.
class CaptureCamera extends ChangeNotifier
    with CaptureZoom, CaptureFlash, CaptureWatch {
  CaptureCamera({
    required this.onError,
    this._listCameras = cachedCameras,
    this._newController = newCaptureController,
    this.streamState = cameraStreamState,
    this.watch = kIsWeb,
  });

  @override
  final bool watch;
  @override
  final CameraStream Function() streamState;

  @override
  bool get canReopen => camera != null && !busy && _opening == null;

  @override
  final void Function(String message) onError;
  final Future<List<CameraDescription>> Function() _listCameras;
  final CameraControllerFactory _newController;

  @override
  CameraController? camera;
  String error = '';

  /// Lỗi có thể hết khi mở lại (máy ảnh đang bận...), không phải do chặn quyền hay máy không có.
  bool canRetry = false;
  bool busy = false;

  /// Số lần bấm chụp: khung ngắm nháy đen mỗi lần tăng.
  int shutterCount = 0;
  Future<void>? _opening;
  int _openGeneration = 0;

  /// Tăng mỗi lần đóng; lần mở đang chạy mà khác số này thì đã bị huỷ.
  int _generation = 0;
  bool _disposed = false;

  bool get ready => camera != null;

  /// Đang mở dở mà bị đóng (app vào nền) thì chờ xong rồi mở lại.
  @override
  Future<void> open() async {
    for (var inflight = _opening; inflight != null; inflight = _opening) {
      if (_openGeneration == _generation) return inflight;
      await inflight;
    }
    if (camera != null || _disposed) return;
    if (error.isNotEmpty) {
      error = '';
      _notify();
    }
    final generation = _openGeneration = _generation;
    final done = _openOnce(generation);
    _opening = done;
    try {
      await done;
    } finally {
      if (identical(_opening, done)) _opening = null;
    }
  }

  Future<void> _openOnce(int generation) async {
    CameraController? next;
    var problem = '';
    var retry = false;
    try {
      final cameras = await _listCameras();
      if (cameras.isEmpty) {
        problem = 'Máy này không có máy ảnh.';
      } else {
        final back = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        next = _newController(back);
        await next.initialize();
      }
    } on CameraException catch (e) {
      forgetCameras();
      retry = !RegExp('Access(Denied|Restricted)').hasMatch(e.code);
      problem = !retry
          ? 'Không mở được máy ảnh. Kiểm tra quyền máy ảnh trong Cài đặt.'
          : 'Không mở được máy ảnh (${e.code}). Bấm Mở máy ảnh để thử lại.';
    } on Exception {
      problem = 'Không mở được máy ảnh trên thiết bị này.';
    }
    final cancelled = _disposed || generation != _generation;
    if (problem.isNotEmpty || cancelled) unawaited(next?.dispose());
    if (cancelled) return;
    camera = problem.isEmpty ? next : null;
    error = problem;
    canRetry = retry;
    if (camera case final c?) {
      await _setup(c);
      startWatch();
    }
    _notify();
  }

  Future<void> _setup(CameraController c) async {
    await applyFlash(c);
    await loadZoom(c);
  }

  /// Nhả máy ảnh (app vào nền, rời màn chụp).
  @override
  Future<void> close() async {
    _generation++;
    stopWatch();
    final c = camera;
    if (c == null) return;
    camera = null;
    _notify();
    await c.dispose();
  }

  /// Ảnh vừa chụp kèm thời điểm (UTC); null khi chưa chụp được.
  Future<(XFile, DateTime)?> takePicture() async {
    final c = camera;
    if (c == null || busy) return null;
    busy = true;
    shutterCount++;
    _notify();
    try {
      final takenAt = DateTime.now().toUtc();
      return (await c.takePicture(), takenAt);
    } on Object {
      // Web có thể ném lỗi khác CameraException (DOMException, StateError):
      // vẫn báo người dùng, không im lặng.
      onError('Chưa chụp được, thử lại nhé.');
      return null;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void notifyZoom() => _notify();

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    stopWatch();
    unawaited(camera?.dispose());
    camera = null;
    super.dispose();
  }
}
