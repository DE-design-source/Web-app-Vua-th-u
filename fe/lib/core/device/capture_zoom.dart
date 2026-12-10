import 'dart:async';

import 'package:camera/camera.dart';

/// Thu phóng của máy ảnh màn chụp: các mức có sẵn trong khoảng máy hỗ trợ và chụm hai ngón (tùy ý, bước 0,1).
mixin CaptureZoom {
  static const List<double> _steps = [0.5, 1, 2, 3, 5, 10];

  CameraController? get camera;
  void Function(String message) get onError;
  void notifyZoom();

  List<double> zoomLevels = const [];
  double zoom = 1;
  double minZoom = 1;
  double maxZoom = 1;
  double _pinchBase = 1;
  double? _zoomTarget;
  CameraController? _zoomingOn;

  Future<void> loadZoom(CameraController c) async {
    try {
      minZoom = await c.getMinZoomLevel();
      maxZoom = await c.getMaxZoomLevel();
      zoomLevels = {
        if (minZoom < 1) (minZoom * 10).ceil() / 10,
        for (final z in _steps)
          if (z >= minZoom && z <= maxZoom) z,
      }.toList()..sort();
      zoom = zoomLevels.contains(1.0) ? 1 : minZoom;
    } on Exception {
      zoomLevels = const [];
      minZoom = maxZoom = zoom = 1;
    }
  }

  /// Đổi mức thu phóng; gọi dồn (khi chụm ngón) thì chỉ gửi mức mới nhất sau lần đang chạy.
  Future<void> setZoom(double level) async {
    final c = camera;
    if (c == null || zoomLevels.isEmpty) return;
    zoom = ((level * 10).round() / 10).clamp(minZoom, maxZoom).toDouble();
    notifyZoom();
    _zoomTarget = zoom;
    if (identical(_zoomingOn, c)) return;
    _zoomingOn = c;
    try {
      while (identical(camera, c)) {
        final target = _zoomTarget;
        if (target == null) break;
        _zoomTarget = null;
        await c.setZoomLevel(target);
      }
    } on Exception {
      if (identical(camera, c)) onError('Không đổi được mức thu phóng.');
    } finally {
      if (identical(_zoomingOn, c)) _zoomingOn = null;
    }
  }

  void startPinch() => _pinchBase = zoom;

  /// [scale] so với lúc bắt đầu chụm ngón.
  void pinch(double scale) => unawaited(setZoom(_pinchBase * scale));
}
