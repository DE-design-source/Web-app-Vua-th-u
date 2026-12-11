import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/features/auth/pages/guest_settings_page.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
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

/// Cài đặt hồ sơ có vòng chờ đọc cài đặt máy ảnh: bơm vài khung thay vì chờ yên.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'khách: 4 tab như thiết kế, Trang chủ là danh sách công khai, mở trang đăng nhập',
    (tester) async {
      final server = _guestServer();
      await _openApp(tester, server);

      final shell = tester.widget<HomeShell>(find.byType(HomeShell));
      expect(shell.guest, isTrue);
      expect(find.text('Chụp ảnh'), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.text('0 công trình, mới chụp trước'), findsOneWidget);
      expect(server.calls, contains('GET /public/map'));

      // Nút người khi chưa đăng nhập: mở Cài đặt hồ sơ (mời đăng nhập ở đó).
      await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
      await _frames(tester);
      expect(find.byType(GuestSettingsPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);

      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await _frames(tester);
      expect(find.text('Cài đặt hồ sơ'), findsNothing);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(
        server.calls.where((c) => c.contains('/ctv/') || c.contains('/houses')),
        isEmpty,
      );
    },
  );

  testWidgets(
    'khách: tab Bản đồ lấy dữ liệu công khai, nút người mở Cài đặt hồ sơ',
    (tester) async {
      final server = _guestServer();
      await _openApp(tester, server);

      await tester.tap(find.text('Bản đồ').last);
      await tester.pumpAndSettle();
      expect(server.calls, contains('GET /public/map'));
      expect(server.calls, isNot(contains('GET /ctv/map')));
      expect(find.byTooltip('Tài khoản và cài đặt'), findsOneWidget);
      expect(find.byTooltip('Thu nhập'), findsNothing);

      await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
      await _frames(tester);
      expect(find.byType(GuestSettingsPage), findsOneWidget);
    },
  );
}
