import 'dart:async';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/account/pages/bank_page.dart';
import 'package:buildmap/features/dossier/pages/dossier_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// CTV mở app (không tự mở máy ảnh) rồi mở trang [route].
Future<AppDeps> _open(WidgetTester tester, String route) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final deps = AppDeps(
    api: signedInServer().client(),
    store: FakeSessionStore(token: 'tok'),
    location: const FakeLocationService(),
  )..ctvAutoCapture = false;
  await tester.pumpWidget(BuildMapApp(deps: deps));
  await _pumpFrames(tester);
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  unawaited(navigator.pushNamed(route));
  await _pumpFrames(tester);
  return deps;
}

void main() {
  testWidgets(
    'hết phiên khi đang ở trang hồ sơ: không đóng trang, Lưu thì mời đăng nhập lại',
    (tester) async {
      final deps = await _open(tester, AppRoutes.dossier(12));
      expect(find.byType(DossierPage), findsOneWidget);

      unawaited(deps.session.signOut(expired: true));
      await _pumpFrames(tester);
      expect(find.byType(DossierPage), findsOneWidget);

      // Chờ câu báo hết phiên tắt rồi mới bấm.
      await tester.pump(const Duration(seconds: 6));
      await tester.tap(find.text('Lưu nháp'));
      await _pumpFrames(tester);
      expect(
        find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
        findsOneWidget,
      );
      expect(find.byType(DossierPage), findsOneWidget);
    },
  );

  testWidgets('hết phiên khi đang ở trang ngân hàng: không đóng trang', (
    tester,
  ) async {
    final deps = await _open(tester, AppRoutes.bank);
    expect(find.byType(BankPage), findsOneWidget);

    unawaited(deps.session.signOut(expired: true));
    await _pumpFrames(tester);
    expect(find.byType(BankPage), findsOneWidget);
  });

  testWidgets('tự đăng xuất: vẫn đóng trang hồ sơ như cũ', (tester) async {
    final deps = await _open(tester, AppRoutes.dossier(12));
    unawaited(deps.session.signOut());
    await _pumpFrames(tester);
    expect(find.byType(DossierPage), findsNothing);
  });
}
