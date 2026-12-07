import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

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
  final controller = ContractorCaptureController(
    repository: FakeContractorRepository(),
    location: location,
    settings: FakeContractorSettingsStore(),
    gallery: FakeGallerySaver(),
  );
  final camera = CaptureCamera(onVideo: (_) {}, onError: (_) {});
  addTearDown(controller.dispose);
  addTearDown(camera.dispose);
  await controller.locate();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: NtCaptureTopBar(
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
    await tester.tap(find.text(NtCaptureTopBar.blockedMessage));
    expect(location.opened, 1);
  });

  testWidgets('web: hiện hướng dẫn cho iPhone, không gọi mở Cài đặt', (
    tester,
  ) async {
    final location = await _pump(tester, canOpenSettings: false);
    expect(find.text(NtCaptureTopBar.blockedMessage), findsNothing);
    expect(find.text(NtCaptureTopBar.webBlockedMessage), findsOneWidget);
    await tester.tap(find.text(NtCaptureTopBar.webBlockedMessage));
    expect(location.opened, 0);
    expect(tester.takeException(), isNull);
  });
}
