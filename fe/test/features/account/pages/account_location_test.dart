import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_capture_settings_store.dart';
import '../../../support/fakes.dart';
import '../fake_account_repository.dart';

/// Định vị giả: [problem] null = đã bật; [current] (hỏi quyền) trả [afterAsk].
class _Location implements LocationService {
  _Location(this.problem, {this.afterAsk});

  LocationProblem? problem;
  final LocationProblem? afterAsk;
  int asked = 0;
  int settings = 0;

  @override
  Future<LocationProblem?> status() async => problem;

  @override
  Future<LocationResult> current() async {
    asked++;
    problem = afterAsk;
    return afterAsk == null
        ? const LocationResult.ok(
            DevicePosition(lat: 10.8, lng: 106.7, accuracy: 5),
          )
        : LocationResult.failed(afterAsk!);
  }

  @override
  Future<DevicePosition?> currentIfGranted() async => null;

  @override
  Future<void> openSettings() async => settings++;
}

Future<void> _open(WidgetTester tester, _Location location) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = signedInServer().client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AccountPage(
        session: session,
        controller: AccountController(
          FakeAccountRepository(),
          session,
          settings: FakeCaptureSettingsStore(),
          canSaveToDevice: false,
        ),
        location: location,
        isWeb: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _on(WidgetTester tester) => tester
    .widget<Switch>(
      find.descendant(
        of: find.widgetWithText(MergeSemantics, 'Định vị'),
        matching: find.byType(Switch),
      ),
    )
    .value;

void main() {
  testWidgets('CTV: đã cho phép vị trí thì công tắc Định vị bật', (
    tester,
  ) async {
    await _open(tester, _Location(null));
    expect(_on(tester), isTrue);
    expect(find.text('Đã bật'), findsOneWidget);
  });

  testWidgets('chưa cho phép: bấm thì app hỏi quyền, cho phép xong bật', (
    tester,
  ) async {
    final loc = _Location(LocationProblem.denied);
    await _open(tester, loc);
    expect(_on(tester), isFalse);
    expect(
      find.text('Chưa cho phép vị trí. Ảnh cần vị trí để được tính.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Định vị'));
    await tester.pumpAndSettle();
    expect(loc.asked, 1);
    expect(_on(tester), isTrue);
    expect(loc.settings, 0);
  });

  testWidgets('đã chặn hẳn: bấm thì mở Cài đặt của máy', (tester) async {
    final loc = _Location(
      LocationProblem.deniedForever,
      afterAsk: LocationProblem.deniedForever,
    );
    await _open(tester, loc);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(loc.settings, 1);
    expect(_on(tester), isFalse);
  });
}
