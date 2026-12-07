import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

enum CaptureMode { photo, video }

typedef CameraControllerFactory = CameraController Function(
  CameraDescription camera, {
  required bool audio,
});

CameraController _defaultController(
  CameraDescription camera, {
  required bool audio,
}) => CameraController(camera, ResolutionPreset.veryHigh, enableAudio: audio);

/// Máy ảnh của màn chụp: mở/đóng, flash, thu phóng, chụp ảnh, quay video.
class CaptureCamera extends ChangeNotifier {
  CaptureCamera({
    required this.onVideo,
    required this.onError,
    this._listCameras = availableCameras,
    this._newController = _defaultController,
  });

  static const Duration maxVideo = Duration(minutes: 3);
  static const List<double> _zoomSteps = [0.5, 1, 2, 5, 10];

  /// Nhận video vừa quay xong (bấm dừng hoặc tự dừng ở [maxVideo]).
  final void Function(XFile file) onVideo;
  final void Function(String message) onError;
  final Future<List<CameraDescription>> Function() _listCameras;
  final CameraControllerFactory _newController;

  CameraController? camera;
  String error = '';
  CaptureMode mode = CaptureMode.photo;
  FlashMode flash = FlashMode.off;
  List<double> zoomLevels = const [];
  double zoom = 1;
  bool busy = false;
  bool recording = false;
  Duration elapsed = Duration.zero;
  Future<void>? _opening;
  int _openGeneration = 0;

  /// Tăng mỗi lần đóng; lần mở đang chạy mà khác số này thì đã bị huỷ.
  int _generation = 0;
  bool _disposed = false;
  Timer? _ticker;

  bool get ready => camera != null;

  /// Đang mở dở mà bị đóng (đổi chế độ) thì chờ xong rồi mở lại.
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
    try {
      final cameras = await _listCameras();
      if (cameras.isEmpty) {
        problem = 'Máy này không có máy ảnh.';
      } else {
        final back = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        );
        next = _newController(back, audio: mode == CaptureMode.video);
        await next.initialize();
      }
    } on CameraException catch (e) {
      problem = e.code == 'CameraAccessDenied'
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
    if (camera case final c?) await _setup(c);
    _notify();
  }

  Future<void> _setup(CameraController c) async {
    try {
      await c.setFlashMode(flash);
    } on Exception {
      flash = FlashMode.off;
    }
    try {
      final min = await c.getMinZoomLevel();
      final max = await c.getMaxZoomLevel();
      zoomLevels = [
        for (final z in _zoomSteps)
          if (z >= min && z <= max) z,
      ];
      zoom = zoomLevels.contains(1.0) ? 1 : min;
    } on Exception {
      zoomLevels = const [];
    }
  }

  /// Nhả máy ảnh (app vào nền, đổi chế độ); video đang quay sẽ bị bỏ.
  Future<void> close() async {
    _generation++;
    final c = camera;
    if (c == null) return;
    _stopTicker();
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

  Future<void> cycleFlash() async {
    final c = camera;
    if (c == null) return;
    final next = switch (flash) {
      FlashMode.off => FlashMode.always,
      FlashMode.always => FlashMode.auto,
      _ => FlashMode.off,
    };
    try {
      await c.setFlashMode(next);
      flash = next;
      _notify();
    } on Exception {
      onError('Máy này không đổi được đèn flash.');
    }
  }

  Future<void> setZoom(double level) async {
    final c = camera;
    if (c == null) return;
    try {
      await c.setZoomLevel(level);
      zoom = level;
      _notify();
    } on Exception {
      onError('Không đổi được mức thu phóng.');
    }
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
    } on CameraException {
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
    try {
      await c.startVideoRecording();
    } on CameraException {
      if (identical(camera, c)) onError('Chưa quay được video, thử lại nhé.');
      return;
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
    } on CameraException {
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
  void dispose() {
    _disposed = true;
    _generation++;
    _stopTicker();
    unawaited(camera?.dispose());
    camera = null;
    super.dispose();
  }
}
