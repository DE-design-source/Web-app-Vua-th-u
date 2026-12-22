import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/widgets/capture_top_bar.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

/// Vị trí đổi được giữa chừng, đếm số lần hỏi.
class _MovingLocation extends FakeLocationService {
  _MovingLocation(this.value, {this.allowed = true});

  LocationResult value;
  bool allowed;
  int asked = 0;

  @override
  Future<LocationResult> current() async {
    asked++;
    return value;
  }

  @override
  Future<DevicePosition?> currentIfGranted() async =>
      allowed ? value.position : null;
}

LocationResult _at(double lat) =>
    LocationResult.ok(DevicePosition(lat: lat, lng: 108.2, accuracy: 5));

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<CaptureController> _open(
  WidgetTester tester,
  _MovingLocation location, {
  Future<List<CameraDescription>> Function()? listCameras,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = CaptureController(
    repository: FakeDossierRepository(),
    location: location,
    maxPhotos: 20,
    minPhotos: 5,
    maxVideos: 5,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: CapturePage(
        controller: controller,
        listCameras: listCameras ?? () async => const [],
      ),
    ),
  );
  await _frames(tester);
  return controller;
}

/// Rời app rồi mở lại.
Future<void> _leaveAndReturn(WidgetTester tester) async {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await _frames(tester);
}

void main() {
  testWidgets('mở lại app ở nơi khác: lấy lại vị trí', (tester) async {
    final location = _MovingLocation(_at(16.05));
    final controller = await _open(tester, location);
    expect(controller.location?.position?.lat, 16.05);

    location.value = _at(16.2);
    await _leaveAndReturn(tester);
    expect(controller.location?.position?.lat, 16.2);
  });

  testWidgets('GPS tắt: câu nhắc riêng; bật rồi quay lại thì hết chặn', (
    tester,
  ) async {
    final location = _MovingLocation(
      const LocationResult.failed(LocationProblem.off),
    );
    final controller = await _open(tester, location);
    expect(find.text(CaptureTopBar.blockedMessage), findsNothing);
    expect(find.textContaining('(GPS) của máy đang tắt'), findsOneWidget);

    location.value = _at(16.05);
    await _leaveAndReturn(tester);
    expect(controller.hasPosition, isTrue);
    expect(find.textContaining('(GPS) của máy đang tắt'), findsNothing);
  });

  testWidgets('chưa cho phép vị trí: quay lại không tự bật hộp hỏi quyền', (
    tester,
  ) async {
    final location = _MovingLocation(
      const LocationResult.failed(LocationProblem.denied),
      allowed: false,
    );
    final controller = await _open(tester, location);
    expect(location.asked, 1);
    await _leaveAndReturn(tester);
    expect(location.asked, 1);

    location
      ..value = _at(16.05)
      ..allowed = true;
    await _leaveAndReturn(tester);
    expect(controller.hasPosition, isTrue);
  });

  testWidgets('máy thật: máy ảnh bận thì có nút Mở máy ảnh để thử lại', (
    tester,
  ) async {
    var calls = 0;
    await _open(
      tester,
      _MovingLocation(_at(16.05)),
      listCameras: () async {
        calls++;
        throw CameraException('cameraInUse', 'busy');
      },
    );
    await tester.tap(find.text('Mở máy ảnh'));
    await _frames(tester);
    expect(calls, 2);
    expect(find.byTooltip('Xem ảnh, video đã chụp'), findsOneWidget);
  });
}
