import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_bottom_bar.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    onError: (_) {},
    listCameras: () async => const [_back],
    newController: (_) => _ReadyController(),
  );
  await camera.open();
  return camera;
}

CaptureController _controller(LocationService location) => CaptureController(
  repository: FakeDossierRepository(),
  location: location,
  maxPhotos: 20,
  minPhotos: 5,
);

void main() {
  test('chưa có GPS: khoá nút chụp ảnh', () async {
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

  testWidgets(
    'bỏ quay video (29/12/2026): chỉ có nút Chụp ảnh, không có Ảnh/Video',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final camera = await _readyCamera();
      final controller = _controller(const FakeLocationService());
      addTearDown(controller.dispose);
      addTearDown(camera.dispose);
      await controller.locate();
      expect(captureShutter(controller, camera, () {}).label, 'Chụp ảnh');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: CaptureBottomBar(
              controller: controller,
              camera: camera,
              onShoot: () {},
              onDone: () {},
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Chụp ảnh'), findsOneWidget);
      expect(find.bySemanticsLabel('Quay video'), findsNothing);
      expect(find.bySemanticsLabel('Chế độ Video'), findsNothing);
      expect(find.text('Video'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets('thẩm định viên có nút Chọn ảnh từ máy, CTV thì không', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final camera = await _readyCamera();
    final controller = _controller(const FakeLocationService());
    addTearDown(controller.dispose);
    addTearDown(camera.dispose);
    await controller.locate();
    var picked = 0;
    Widget bar({VoidCallback? onPick}) => MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: CaptureBottomBar(
          controller: controller,
          camera: camera,
          onShoot: () {},
          onDone: () {},
          onPick: onPick,
        ),
      ),
    );
    await tester.pumpWidget(bar());
    expect(find.bySemanticsLabel('Chọn ảnh từ máy'), findsNothing);

    await tester.pumpWidget(bar(onPick: () => picked++));
    await tester.tap(find.bySemanticsLabel('Chọn ảnh từ máy'));
    expect(picked, 1);
    semantics.dispose();
  });
}
