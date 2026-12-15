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

Future<void> _open(
  WidgetTester tester,
  FakeCaptureSettingsStore store, {
  bool canSave = true,
}) async {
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
          settings: store,
          canSaveToDevice: canSave,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _switchOn(WidgetTester tester) => tester
    .widget<Switch>(
      find.descendant(
        of: find.widgetWithText(MergeSemantics, 'Lưu ảnh vào máy'),
        matching: find.byType(Switch),
      ),
    )
    .value;

void main() {
  testWidgets('CTV: lưu ảnh vào máy mặc định bật, tắt được', (tester) async {
    final store = FakeCaptureSettingsStore();
    await _open(tester, store);
    expect(_switchOn(tester), isTrue);

    await tester.tap(find.text('Lưu ảnh vào máy'));
    await tester.pumpAndSettle();
    expect(store.saveToDevice, isFalse);
    expect(_switchOn(tester), isFalse);
    expect(find.text('Đã tắt lưu ảnh vào máy.'), findsOneWidget);
  });

  testWidgets('đã tắt trước đó thì công tắc hiện tắt', (tester) async {
    await _open(tester, FakeCaptureSettingsStore(saveToDevice: false));
    expect(_switchOn(tester), isFalse);
  });

  testWidgets('web (không có thư viện ảnh): không hiện công tắc', (
    tester,
  ) async {
    await _open(tester, FakeCaptureSettingsStore(), canSave: false);
    expect(find.text('Lưu ảnh vào máy'), findsNothing);
  });
}
