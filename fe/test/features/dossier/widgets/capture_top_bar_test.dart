import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

class _BlockedLocation extends FakeLocationService {
  _BlockedLocation()
    : super(const LocationResult.failed(LocationProblem.deniedForever));

  int opened = 0;

  @override
  Future<void> openSettings() async => opened++;
}

Future<_BlockedLocation> _pump(
  WidgetTester tester, {
  required bool canOpenSettings,
}) async {
  final location = _BlockedLocation();
  final controller = CaptureController(
    repository: FakeDossierRepository(),
    location: location,
    maxPhotos: 20,
    minPhotos: 5,
    maxVideos: 5,
  );
  final camera = CaptureCamera(onVideo: (_) {}, onError: (_) {});
  addTearDown(controller.dispose);
  addTearDown(camera.dispose);
  await controller.locate();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: CaptureTopBar(
          controller: controller,
          camera: camera,
          onClose: () {},
          canOpenSettings: canOpenSettings,
        ),
      ),
    ),
  );
  return location;
}

void main() {
  testWidgets('máy thật: chạm dải nhắc thì mở Cài đặt', (tester) async {
    final location = await _pump(tester, canOpenSettings: true);
    await tester.tap(find.text(CaptureTopBar.blockedMessage));
    expect(location.opened, 1);
  });

  testWidgets('web: hiện hướng dẫn cho iPhone, không gọi mở Cài đặt', (
    tester,
  ) async {
    final location = await _pump(tester, canOpenSettings: false);
    expect(find.text(CaptureTopBar.blockedMessage), findsNothing);
    expect(find.text(CaptureTopBar.webBlockedMessage), findsOneWidget);
    expect(
      CaptureTopBar.webBlockedMessage,
      contains('Dịch vụ định vị > Trang web Safari'),
    );
    await tester.tap(find.text(CaptureTopBar.webBlockedMessage));
    expect(location.opened, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('GPS sai số lớn: nhắc "GPS yếu", ra chỗ thoáng', (tester) async {
    final controller = CaptureController(
      repository: FakeDossierRepository(),
      location: const FakeLocationService(
        LocationResult.ok(DevicePosition(lat: 16, lng: 108, accuracy: 150)),
      ),
      maxPhotos: 20,
      minPhotos: 5,
      maxVideos: 5,
    );
    final camera = CaptureCamera(onVideo: (_) {}, onError: (_) {});
    addTearDown(controller.dispose);
    addTearDown(camera.dispose);
    await controller.locate();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: CaptureTopBar(controller: controller, camera: camera),
        ),
      ),
    );
    expect(find.text('GPS yếu ±150m, ra chỗ thoáng'), findsOneWidget);
  });
}
