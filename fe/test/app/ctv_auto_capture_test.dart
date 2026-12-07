import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Route khác chỉ là trang giả, ghi lại tên.
Widget _app(AppDeps deps, List<String> pushed) => MaterialApp(
  theme: AppTheme.light,
  home: AppGate(deps: deps),
  onGenerateRoute: (settings) {
    final name = settings.name ?? '';
    pushed.add(name);
    return PageRouteBuilder<Object?>(
      settings: settings,
      pageBuilder: (_, _, _) =>
          AppPage(title: 'Trang $name', body: const SizedBox.shrink()),
    );
  },
);

Future<AppDeps> _deps({String? token}) async {
  final deps = AppDeps(
    api: signedInServer().client(),
    store: FakeSessionStore(token: token),
    location: const FakeLocationService(),
    guestAutoCapture: false,
    ctvAutoCapture: true,
  );
  await deps.session.start();
  return deps;
}

void main() {
  testWidgets('web: CTV mở app với phiên sẵn có tự mở máy ảnh một lần', (
    tester,
  ) async {
    final deps = await _deps(token: 'tok');
    expect(deps.session.status, SessionStatus.signedIn);
    final pushed = <String>[];
    await tester.pumpWidget(_app(deps, pushed));
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture]);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture]);
    expect(deps.ctvAutoCapture, isFalse);
  });

  testWidgets('web: khách vừa đăng nhập CTV không tự mở máy ảnh', (
    tester,
  ) async {
    final deps = await _deps();
    expect(deps.session.status, SessionStatus.signedOut);
    final pushed = <String>[];
    await tester.pumpWidget(_app(deps, pushed));
    await tester.pumpAndSettle();
    await deps.session.signIn('tok', '0901234567');
    await tester.pumpAndSettle();
    expect(deps.session.status, SessionStatus.signedIn);
    expect(pushed, isNot(contains(AppRoutes.capture)));
    expect(deps.ctvAutoCapture, isFalse);
  });
}
