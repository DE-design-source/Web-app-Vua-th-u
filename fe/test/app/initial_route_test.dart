import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/pages/dossier_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Mở app như khi tải lại trang web đang ở [route] (vd `/#/capture`).
Future<void> _openAt(WidgetTester tester, String route, {String? token}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.binding.platformDispatcher.defaultRouteNameTestValue = route;
  addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);
  await tester.pumpWidget(
    BuildMapApp(
      deps: AppDeps(
        api: signedInServer().client(),
        store: FakeSessionStore(token: token),
        location: const FakeLocationService(),
      ),
    ),
  );
  // Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

Finder _shells() => find.byType(HomeShell, skipOffstage: false);

void main() {
  testWidgets('khách tải lại ở /capture: chỉ một khung khách', (tester) async {
    await _openAt(tester, '/capture');
    expect(_shells(), findsOneWidget);
    expect(find.byType(CapturePage), findsOneWidget);
    _navigator(tester).pop();
    await tester.pumpAndSettle();
    expect(_navigator(tester).canPop(), isFalse);
    expect(find.byKey(const ValueKey('guest')), findsOneWidget);
  });

  testWidgets('khách tải lại ở /login: về trang gốc', (tester) async {
    await _openAt(tester, '/login');
    if (find.byType(CapturePage).evaluate().isNotEmpty) {
      _navigator(tester).pop();
      await tester.pumpAndSettle();
    }
    expect(_navigator(tester).canPop(), isFalse);
    expect(_shells(), findsOneWidget);
    expect(find.text('Đăng nhập Vua Thầu Map'), findsNothing);
  });

  testWidgets('CTV tải lại ở /dossiers/12: chỉ khung CTV', (tester) async {
    await _openAt(tester, '/dossiers/12', token: 'tok');
    // Phiên CTV khôi phục lúc mở app thì máy ảnh tự mở một lần; đóng nó trước.
    expect(find.byType(CapturePage), findsOneWidget);
    _navigator(tester).pop();
    await tester.pumpAndSettle();
    expect(_navigator(tester).canPop(), isFalse);
    expect(_shells(), findsOneWidget);
    expect(find.byKey(const ValueKey('ctv')), findsOneWidget);
    expect(find.byType(DossierPage, skipOffstage: false), findsNothing);
  });
}
