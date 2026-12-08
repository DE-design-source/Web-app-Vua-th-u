import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/features/auth/widgets/guest_prompt.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

FakeServer _guestServer() => FakeServer()
  ..on('GET /config', configJson)
  ..on('GET /public/map', {
    'points': <Object?>[],
    'provinces': <Object?>[],
    'stale_days': 90,
  });

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _openApp(WidgetTester tester, FakeServer server) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BuildMapApp(
      deps: AppDeps(
        api: server.client(),
        store: FakeSessionStore(),
        location: const FakeLocationService(),
      ),
    ),
  );
  await _pumpFrames(tester);
  expect(find.byType(CapturePage), findsOneWidget);
  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'khách: 4 tab như thiết kế, Trang chủ mời đăng nhập, mở trang đăng nhập',
    (tester) async {
      final server = _guestServer();
      await _openApp(tester, server);

      final shell = tester.widget<HomeShell>(find.byType(HomeShell));
      expect(shell.guest, isTrue);
      expect(find.text('Chụp ảnh'), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(
        find.text('Đăng nhập để xem nhật ký công trình của bạn'),
        findsOneWidget,
      );

      await tester.tap(
        find
            .descendant(
              of: find.byType(GuestPrompt).first,
              matching: find.text('Đăng nhập'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Đăng nhập hoặc tạo tài khoản'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Bạn là'), findsNothing);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(
        server.calls.where((c) => c.contains('/ctv/') || c.contains('/houses')),
        isEmpty,
      );
    },
  );

  testWidgets('khách: tab Bản đồ lấy dữ liệu công khai, có nút Đăng nhập', (
    tester,
  ) async {
    final server = _guestServer();
    await _openApp(tester, server);

    await tester.tap(find.text('Bản đồ').last);
    await tester.pumpAndSettle();
    expect(server.calls, contains('GET /public/map'));
    expect(server.calls, isNot(contains('GET /ctv/map')));
    expect(find.byTooltip('Đăng nhập'), findsOneWidget);
    expect(find.byTooltip('Thu nhập'), findsNothing);

    await tester.tap(find.byTooltip('Đăng nhập'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Đăng nhập hoặc tạo tài khoản'), findsOneWidget);
  });
}
