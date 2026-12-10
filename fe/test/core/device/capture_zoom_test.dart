import 'dart:async';

import 'package:buildmap/core/device/capture_camera.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';

const _back = CameraDescription(
  name: 'back',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

class _FakeController extends Fake implements CameraController {
  _FakeController(this.min, this.max);

  final double min;
  final double max;
  final sent = <double>[];
  Completer<void>? hold;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<double> getMinZoomLevel() async => min;

  @override
  Future<double> getMaxZoomLevel() async => max;

  @override
  Future<void> setZoomLevel(double zoom) async {
    sent.add(zoom);
    await hold?.future;
  }
}

Future<(CaptureCamera, _FakeController)> _open(double min, double max) async {
  final c = _FakeController(min, max);
  final camera = CaptureCamera(
    onVideo: (_) {},
    onError: (_) {},
    listCameras: () async => const [_back],
    newController: (_, {required mode}) => c,
  );
  addTearDown(camera.dispose);
  await camera.open();
  return (camera, c);
}

void main() {
  test(
    'mức có sẵn: thêm mức nhỏ nhất của máy và các mức trong khoảng',
    () async {
      final (camera, _) = await _open(0.6, 8);
      expect(camera.zoomLevels, [0.6, 1, 2, 3, 5]);
      expect(camera.zoom, 1);
    },
  );

  test(
    'chụm ngón: zoom tùy ý theo tỉ lệ, bước 0,1, không vượt khoảng máy',
    () async {
      final (camera, c) = await _open(1, 8);
      camera.startPinch();
      camera.pinch(2.73);
      await pumpEventQueue();
      expect(camera.zoom, 2.7);
      camera.startPinch();
      camera.pinch(10);
      await pumpEventQueue();
      expect(camera.zoom, 8);
      camera.pinch(0.01);
      await pumpEventQueue();
      expect(camera.zoom, 1);
      expect(c.sent, [2.7, 8, 1]);
    },
  );

  test('gọi dồn khi máy chưa kịp: chỉ gửi mức mới nhất', () async {
    final (camera, c) = await _open(1, 8);
    final hold = c.hold = Completer<void>();
    unawaited(camera.setZoom(2));
    await pumpEventQueue();
    unawaited(camera.setZoom(3));
    unawaited(camera.setZoom(4));
    c.hold = null;
    hold.complete();
    await pumpEventQueue();
    expect(c.sent, [2, 4]);
    expect(camera.zoom, 4);
  });
}
