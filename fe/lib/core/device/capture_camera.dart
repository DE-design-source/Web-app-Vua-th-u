import 'dart:async';

import 'package:buildmap/core/device/capture_camera_controller.dart';
import 'package:buildmap/core/device/capture_flash.dart';
import 'package:buildmap/core/device/capture_watch.dart';
import 'package:buildmap/core/device/capture_zoom.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

export 'package:buildmap/core/device/capture_camera_controller.dart';
export 'package:buildmap/core/device/capture_watch.dart';

/// Máy ảnh của màn chụp: mở/đóng, flash, thu phóng, chụp ảnh, quay video.
class CaptureCamera extends ChangeNotifier
    with CaptureZoom, CaptureFlash, CaptureWatch {
  CaptureCamera({
    required this.onVideo,
    required this.onError,
    this._listCameras = cachedCameras,
    this._newController = newCaptureController,
    this.maxVideo = const Duration(minutes: 3),
    this.streamState = cameraStreamState,
    this.watch = kIsWeb,
  });

  @override
  final bool watch;
  @override
  final CameraStream Function() streamState;

  @override
  bool get canReopen =>
      camera != null && !busy && !recording && _opening == null;

  /// Quay tới đây thì tự dừng (xem [captureVideoLimit]).
  final Duration maxVideo;

  /// Nhận video vừa quay xong (bấm dừng hoặc tự dừng ở [maxVideo]).
  final void Function(XFile file) onVideo;
  @override
  final void Function(String message) onError;
  final Future<List<CameraDescription>> Function() _listCameras;
  final CameraControllerFactory _newController;

  @override
  CameraController? camera;
  String error = '';

  /// Lỗi có thể hết khi mở lại (máy ảnh đang bận...), không phải do chặn quyền hay máy không có.
  bool canRetry = false;
  CaptureMode mode = CaptureMode.photo;
  bool busy = false;
  bool recording = false;
  Duration elapsed = Duration.zero;

  /// Thời gian còn quay được, hiện trên khung ngắm lúc quay.
  Duration get remaining =>
      elapsed >= maxVideo ? Duration.zero : maxVideo - elapsed;
  Future<void>? _opening;
  int _openGeneration = 0;

  /// Tăng mỗi lần đóng; lần mở đang chạy mà khác số này thì đã bị huỷ.
  int _generation = 0;
  bool _disposed = false;

  /// Video đang quay bị bỏ khi rời app; báo lúc mở lại vì lúc đó người dùng mới nhìn màn hình.
  bool _droppedVideo = false;
  Timer? _ticker;

  bool get ready => camera != null;

  /// Đang mở dở mà bị đóng (đổi chế độ) thì chờ xong rồi mở lại.
  @override
  Future<void> open() async {
    for (var inflight = _opening; inflight != null; inflight = _opening) {
      if (_openGeneration == _generation) return inflight;
      await inflight;
    }
    if (camera != null || _disposed) return;
    if (_droppedVideo) {
      _droppedVideo = false;
      onError('Video đang quay đã bị bỏ vì rời app. Quay lại video nhé.');
    }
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
        next = _newController(back, mode: mode);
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

  /// Nhả máy ảnh (app vào nền, đổi chế độ); video đang quay sẽ bị bỏ.
  @override
  Future<void> close() async {
    _generation++;
    stopWatch();
    final c = camera;
    if (c == null) return;
    _stopTicker();
    if (recording && !busy) _droppedVideo = true;
    recording = false;
    camera = null;
    _notify();
    await c.dispose();
  }

  Future<void> setMode(CaptureMode next) async {
    if (next == mode || recording || busy) return;
    mode = next;
    await close();
    await open();
  }

  /// Ảnh vừa chụp kèm thời điểm (UTC); null khi chưa chụp được.
  Future<(XFile, DateTime)?> takePicture() async {
    final c = camera;
    if (c == null || busy) return null;
    busy = true;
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

  Future<void> startRecording() async {
    final c = camera;
    if (c == null || recording || busy) return;
    busy = true;
    _notify();
    try {
      await c.startVideoRecording();
    } on Object {
      // Web có thể ném lỗi khác CameraException, như lúc chụp ảnh.
      if (identical(camera, c)) onError('Chưa quay được video, thử lại nhé.');
      return;
    } finally {
      busy = false;
      _notify();
    }
    if (!identical(camera, c) || recording) return;
    recording = true;
    elapsed = Duration.zero;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsed += const Duration(seconds: 1);
      _notify();
      if (elapsed >= maxVideo) unawaited(stopRecording());
    });
    _notify();
  }

  Future<void> stopRecording() async {
    final c = camera;
    if (c == null || !recording || busy) return;
    _stopTicker();
    busy = true;
    _notify();
    try {
      final file = await c.stopVideoRecording();
      recording = false;
      onVideo(file);
    } on Object {
      recording = false;
      onError('Không lưu được video vừa quay.');
    } finally {
      busy = false;
      _notify();
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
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
    _stopTicker();
    unawaited(camera?.dispose());
    camera = null;
    super.dispose();
  }
}
