import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/site/pages/public_site_list_page.dart';
import 'package:buildmap/shared/layout/app_page.dart';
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

/// Route khác chỉ là trang giả, ghi lại tên; [capture] thay trang chụp nếu có.
Widget _app(
  Widget home,
  List<String> pushed, {
  Widget Function()? capture,
  Widget Function()? other,
}) => MaterialApp(
  theme: AppTheme.light,
  home: home,
  onGenerateRoute: (settings) {
    final name = settings.name ?? '';
    pushed.add(name);
    return PageRouteBuilder<Object?>(
      settings: settings,
      pageBuilder: (_, _, _) => switch (name) {
        AppRoutes.capture when capture != null => capture(),
        '/other' when other != null => other(),
        _ => AppPage(title: 'Trang $name', body: const SizedBox.shrink()),
      },
    );
  },
);

Future<AppDeps> _deps(FakeServer server, {String? token}) async {
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(token: token),
    location: const FakeLocationService(),
  );
  await deps.session.start();
  return deps;
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Mở khung CTV ở chế độ khách.
Future<List<String>> _openGuest(WidgetTester tester, FakeServer server) async {
  _phone(tester);
  final deps = await _deps(server);
  expect(deps.session.status, SessionStatus.signedOut);
  final pushed = <String>[];
  await tester.pumpWidget(_app(HomeShell(deps: deps, guest: true), pushed));
  await tester.pumpAndSettle();
  return pushed;
}

void _back(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();

void main() {
  testWidgets('khách: tự mở màn chụp một lần khi vào', (tester) async {
    final pushed = await _openGuest(tester, _guestServer());
    expect(pushed, [AppRoutes.capture]);
    expect(find.text('Trang ${AppRoutes.capture}'), findsOneWidget);
    _back(tester);
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture]);
    expect(find.byType(PublicSiteListPage), findsOneWidget);
  });

  testWidgets('web: khách vào Trang chủ, bấm Chụp ảnh mới mở máy ảnh', (
    tester,
  ) async {
    _phone(tester);
    final server = _guestServer();
    final deps = AppDeps(
      api: server.client(),
      store: FakeSessionStore(),
      location: const FakeLocationService(),
      guestAutoCapture: false,
    );
    await deps.session.start();
    final pushed = <String>[];
    await tester.pumpWidget(_app(HomeShell(deps: deps, guest: true), pushed));
    await tester.pumpAndSettle();
    expect(pushed, isEmpty);
    expect(find.byType(PublicSiteListPage), findsWidgets);
    await tester.tap(find.text('Chụp ảnh'));
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture]);
  });

  testWidgets(
    'khách: thanh dưới Trang chủ, Dự án, Chụp ảnh, Khám phá, Bản đồ; mời đăng nhập',
    (tester) async {
      final server = _guestServer();
      final pushed = await _openGuest(tester, server);
      _back(tester);
      await tester.pumpAndSettle();
      for (final label in ['Trang chủ', 'Dự án', 'Khám phá']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.text('Chụp ảnh'), findsOneWidget);
      expect(find.text('Bản đồ'), findsOneWidget);
      expect(find.text('Hồ sơ'), findsNothing);
      expect(find.text('0 công trình, mới chụp trước'), findsOneWidget);
      expect(server.calls, contains('GET /public/map'));
      await tester.tap(find.byTooltip('Tài khoản và cài đặt'));
      await tester.pumpAndSettle();
      expect(pushed.last, AppRoutes.guestSettings);
      expect(server.calls.where((c) => c.startsWith('GET /ctv')), isEmpty);
      expect(server.calls.where((c) => c.startsWith('GET /houses')), isEmpty);
      expect(server.calls, isNot(contains('GET /feedback/ask')));
    },
  );

  for (final tab in ['Dự án', 'Khám phá']) {
    testWidgets('khách: $tab cần đăng nhập, mở hộp mời đăng nhập', (
      tester,
    ) async {
      final server = _guestServer();
      final pushed = await _openGuest(tester, server);
      _back(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(
        find.text('Bạn phải đăng nhập để thực hiện tính năng này'),
        findsOneWidget,
      );
      expect(server.calls, isNot(contains('GET /public/nt/explore')));
      await tester.tap(find.text('Để sau'));
      await tester.pumpAndSettle();
      expect(find.byType(PublicSiteListPage), findsOneWidget);
      expect(pushed, [AppRoutes.capture]);

      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đăng nhập').last);
      await tester.pumpAndSettle();
      expect(pushed.last, AppRoutes.login);
    });
  }

  testWidgets('khách: bấm Chụp ảnh mở lại màn chụp, không mở hồ sơ', (
    tester,
  ) async {
    final server = _guestServer();
    final pushed = await _openGuest(tester, server);
    _back(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chụp ảnh'));
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture, AppRoutes.capture]);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop(7);
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture, AppRoutes.capture]);
    expect(find.byType(PublicSiteListPage), findsWidgets);
    expect(server.calls, isNot(contains('GET /feedback/ask')));
  });

  testWidgets('khách: tab Bản đồ tải dữ liệu công khai', (tester) async {
    final server = _guestServer();
    await _openGuest(tester, server);
    _back(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bản đồ'));
    await tester.pumpAndSettle();
    expect(server.calls, contains('GET /public/map'));
    expect(server.calls, isNot(contains('GET /ctv/map')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('CTV hết phiên thành khách: không tự mở lại máy ảnh', (
    tester,
  ) async {
    _phone(tester);
    final deps = await _deps(signedInServer(), token: 'tok');
    final pushed = <String>[];
    await tester.pumpWidget(_app(AppGate(deps: deps), pushed));
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture]);
    _back(tester);
    await tester.pumpAndSettle();
    await deps.session.signOut(expired: true);
    await tester.pumpAndSettle();
    expect(find.byType(PublicSiteListPage), findsOneWidget);
    expect(pushed, [AppRoutes.capture]);
  });

  testWidgets('khung khách không ở trang gốc: không tự mở máy ảnh', (
    tester,
  ) async {
    _phone(tester);
    final deps = await _deps(_guestServer());
    final pushed = <String>[];
    await tester.pumpWidget(
      _app(
        const AppPage(title: 'Gốc', body: SizedBox.shrink()),
        pushed,
        other: () => HomeShell(deps: deps, guest: true),
      ),
    );
    unawaited(
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/other'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PublicSiteListPage), findsOneWidget);
    expect(pushed, ['/other']);
    expect(deps.guestAutoCapture, isTrue);
  });

  testWidgets('khách đăng nhập CTV lúc gửi: khung mới tải lại hồ sơ', (
    tester,
  ) async {
    _phone(tester);
    final server = signedInServer();
    final deps = await _deps(server);
    final pushed = <String>[];
    await tester.pumpWidget(
      _app(
        AppGate(deps: deps),
        pushed,
        capture: () => _FakeCapture(deps: deps),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Gửi'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(pushed, [AppRoutes.capture, AppRoutes.dossier(123)]);
    final loads = server.calls.where((c) => c == 'GET /ctv/home').length;
    _back(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ctv')), findsOneWidget);
    expect(
      server.calls.where((c) => c == 'GET /ctv/home').length,
      greaterThan(loads),
    );
  });
}

/// Màn chụp giả: đăng nhập CTV (như sau /login) rồi trả về hồ sơ mới số 123.
class _FakeCapture extends StatelessWidget {
  const _FakeCapture({required this.deps});

  final AppDeps deps;

  Future<void> _onSend(BuildContext context) async {
    await deps.session.signIn('tok', '0900000001');
    if (context.mounted) Navigator.pop(context, 123);
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Chụp',
    body: GestureDetector(
      onTap: () => _onSend(context),
      child: const Text('Gửi'),
    ),
  );
}
