import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Trang mở `/login` rồi chờ kết quả, như khung khách hoặc màn chụp.
class _Opener extends StatefulWidget {
  const _Opener();

  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  String _state = 'chưa mở';

  Future<void> _onOpen() async {
    await Navigator.pushNamed(context, AppRoutes.login);
    if (mounted) setState(() => _state = 'đã về');
  }

  @override
  Widget build(BuildContext context) => Center(
    child: GestureDetector(
      onTap: () => unawaited(_onOpen()),
      child: Text('Mở $_state'),
    ),
  );
}

Future<AppDeps> _open(WidgetTester tester, FakeServer server) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(role: 'ctv'),
    location: const FakeLocationService(),
  );
  await deps.session.start();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: const Material(child: _Opener()),
      onGenerateRoute: (settings) => buildRoute(deps, settings),
    ),
  );
  await tester.tap(find.text('Mở chưa mở'));
  await tester.pumpAndSettle();
  expect(find.byType(LoginPage), findsOneWidget);
  return deps;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('đăng nhập xong: đóng trang đăng nhập, về nơi mở', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('GET /config', configJson)
      ..on('GET /me', meJson)
      ..on('POST /auth/phone', {
        'registered': true,
        'phone': '0900000001',
        'access_token': 'tok',
        'expires_in': 2592000,
        'user': meJson['user'],
      });
    final deps = await _open(tester, server);
    await tester.enterText(find.byType(TextField), '0900000001');
    await _tap(tester, 'Tiếp tục');
    await _tap(tester, 'Cá nhân');
    await _tap(tester, 'Tiếp tục');
    expect(find.byType(LoginPage), findsNothing);
    expect(find.text('Mở đã về'), findsOneWidget);
    expect(deps.session.status, SessionStatus.signedIn);
  });

  testWidgets('đăng ký CTV từ trang đăng nhập: đóng cả hai, về nơi mở', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('GET /config', configJson)
      ..on('GET /me', meJson)
      ..on('POST /auth/phone', {
        'registered': false,
        'phone': '0912345678',
        'user': null,
        'access_token': '',
        'expires_in': 0,
      })
      ..on('POST /auth/register', {
        'access_token': 'new',
        'expires_in': 2592000,
        'user': meJson['user'],
      }, status: 201);
    final deps = await _open(tester, server);
    await tester.enterText(find.byType(TextField), '0912345678');
    await _tap(tester, 'Tiếp tục');
    expect(find.byType(RolePage), findsOneWidget);
    await _tap(tester, 'Cộng tác viên');
    await _tap(tester, 'Tiếp tục');
    expect(find.byType(RegisterPage), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Trần B');
    await _tap(tester, 'Bắt đầu dùng');
    expect(find.byType(RegisterPage), findsNothing);
    expect(find.byType(RolePage), findsNothing);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.text('Mở đã về'), findsOneWidget);
    expect(deps.session.status, SessionStatus.signedIn);
  });

  testWidgets('quay lại không đăng nhập: vẫn là khách', (tester) async {
    final deps = await _open(
      tester,
      FakeServer()..on('GET /config', configJson),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Mở đã về'), findsOneWidget);
    expect(deps.session.isGuest, isTrue);
  });
}
