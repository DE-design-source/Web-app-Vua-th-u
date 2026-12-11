import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_bottom_bar.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

const _back = CameraDescription(
  name: 'back',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

class _ReadyController extends Fake implements CameraController {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> setFlashMode(FlashMode mode) async {}

  @override
  Future<double> getMinZoomLevel() async => 1;

  @override
  Future<double> getMaxZoomLevel() async => 5;
}

Future<CaptureCamera> _readyCamera() async {
  final camera = CaptureCamera(
    onVideo: (_) {},
    onError: (_) {},
    listCameras: () async => const [_back],
    newController: (_, {required mode}) => _ReadyController(),
  );
  await camera.open();
  return camera;
}

CaptureController _controller(LocationService location) => CaptureController(
  repository: FakeDossierRepository(),
  location: location,
  maxPhotos: 20,
  minPhotos: 5,
  maxVideos: 5,
);

void main() {
  test('chưa có GPS: khoá nút chụp ảnh, vẫn quay video được', () async {
    final camera = await _readyCamera();
    final controller = _controller(
      const FakeLocationService(
        LocationResult.failed(LocationProblem.unavailable),
      ),
    );
    addTearDown(controller.dispose);
    addTearDown(camera.dispose);
    expect(camera.ready, isTrue);

    expect(captureShutter(controller, camera, () {}).onTap, isNull);
    await controller.locate();
    expect(captureShutter(controller, camera, () {}).onTap, isNull);

    await camera.setMode(CaptureMode.video);
    expect(captureShutter(controller, camera, () {}).onTap, isNotNull);
  });

  test('có GPS: chụp được', () async {
    final camera = await _readyCamera();
    final controller = _controller(const FakeLocationService());
    addTearDown(controller.dispose);
    addTearDown(camera.dispose);

    await controller.locate();

    expect(controller.hasPosition, isTrue);
    expect(captureShutter(controller, camera, () {}).onTap, isNotNull);
  });
}
