import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_account_repository.dart';

Future<List<String>> _open(WidgetTester tester, {required bool on}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final me = {
    ...meJson,
    'user': {...meJson['user']! as Map<String, Object?>, 'appraiser': on},
  };
  final server = signedInServer()..on('GET /me', me);
  final api = server.client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  final pushed = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AccountPage(
        session: session,
        controller: AccountController(FakeAccountRepository(), session),
      ),
      onGenerateRoute: (settings) {
        pushed.add(settings.name ?? '');
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await tester.pumpAndSettle();
  return pushed;
}

void main() {
  testWidgets('CTV có cờ thẩm định viên: có mục Thẩm định công trình', (
    tester,
  ) async {
    final pushed = await _open(tester, on: true);

    await tester.tap(find.text('Thẩm định công trình'));
    await tester.pumpAndSettle();
    expect(pushed, ['/appraisals']);
  });

  testWidgets('CTV thường không thấy mục Thẩm định', (tester) async {
    await _open(tester, on: false);
    expect(find.text('Thẩm định công trình'), findsNothing);
    expect(find.text('Thẩm định'), findsNothing);
  });
}
