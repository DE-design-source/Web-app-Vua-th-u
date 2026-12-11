import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/site/pages/public_site_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

AppDeps _deps(FakeServer server, {String? token}) => AppDeps(
  api: server.client(),
  store: FakeSessionStore(token: token),
  location: const FakeLocationService(),
);

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// CTV mở app, vào màn chụp và có 2 ảnh chưa gửi.
Future<AppDeps> _captureWithShots(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final deps = _deps(signedInServer(), token: 'tok');
  await tester.pumpWidget(BuildMapApp(deps: deps));
  await _pumpFrames(tester);
  if (find.byType(CapturePage).evaluate().isEmpty) {
    unawaited(_navigator(tester).pushNamed(AppRoutes.capture));
    await _pumpFrames(tester);
  }
  final page = tester.widget<CapturePage>(find.byType(CapturePage));
  page.controller.addPicked([
    for (var i = 0; i < 2; i++)
      ShotModel(name: 'a$i.jpg', bytes: Uint8List.fromList([i])),
  ]);
  await _pumpFrames(tester);
  return deps;
}

void main() {
  testWidgets(
    'hết phiên giữa chừng: giữ màn chụp và ảnh, Xong mời đăng nhập lại',
    (tester) async {
      final deps = await _captureWithShots(tester);

      unawaited(deps.session.signOut(expired: true));
      await _pumpFrames(tester);

      expect(find.byType(CapturePage), findsOneWidget);
      final page = tester.widget<CapturePage>(find.byType(CapturePage));
      expect(page.controller.shots, hasLength(2));
      expect(find.textContaining('hết hạn'), findsOneWidget);

      // Chờ câu báo hết phiên (snackbar) tắt rồi mới bấm Xong.
      await tester.pump(const Duration(seconds: 6));
      await _pumpFrames(tester);
      await tester.tap(find.textContaining('Xong ·'));
      await _pumpFrames(tester);
      expect(
        find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
        findsOneWidget,
      );
      expect(page.controller.shots, hasLength(2));
    },
  );

  testWidgets('tự đăng xuất: vẫn đóng các trang con như cũ', (tester) async {
    final deps = await _captureWithShots(tester);

    unawaited(deps.session.signOut());
    await _pumpFrames(tester);

    expect(find.byType(CapturePage), findsNothing);
  });

  testWidgets('câu báo hết phiên chỉ hiện ở lần mở trang đăng nhập đầu', (
    tester,
  ) async {
    final deps = _deps(FakeServer()..on('GET /config', configJson));
    await deps.session.start();
    await deps.session.signOut(expired: true);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SizedBox.shrink(),
        onGenerateRoute: (settings) => buildRoute(deps, settings),
      ),
    );
    unawaited(_navigator(tester).pushNamed(AppRoutes.login));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.textContaining('hết hạn'), findsOneWidget);

    _navigator(tester).pop();
    await tester.pumpAndSettle();
    unawaited(_navigator(tester).pushNamed(AppRoutes.login));
    await tester.pumpAndSettle();
    expect(find.textContaining('hết hạn'), findsNothing);
  });

  testWidgets('trang công trình công khai: đăng nhập xong thì bỏ nút mời', (
    tester,
  ) async {
    final deps = _deps(signedInServer()..on('GET /config', configJson));
    await deps.session.start();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SizedBox.shrink(),
        onGenerateRoute: (settings) => buildRoute(deps, settings),
      ),
    );
    unawaited(_navigator(tester).pushNamed(AppRoutes.publicSite(5)));
    await tester.pumpAndSettle();
    PublicSitePage page() =>
        tester.widget<PublicSitePage>(find.byType(PublicSitePage));
    final controller = page().controller;
    expect(page().onLogin, isNotNull);

    await deps.session.signIn('tok', '0900000001');
    await tester.pumpAndSettle();

    expect(page().onLogin, isNull);
    expect(page().controller, same(controller));
  });
}
