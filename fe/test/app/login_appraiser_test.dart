import 'dart:async';
import 'dart:convert';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/appraisal/pages/appraisal_list_page.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Trang gốc mở `/login` như bước chọn vai trò: ô Thẩm định viên, SĐT điền sẵn, chưa tự gửi.
class _Opener extends StatelessWidget {
  const _Opener({this.role = UserRole.appraiser});

  final UserRole role;

  @override
  Widget build(BuildContext context) => Center(
    child: GestureDetector(
      onTap: () => unawaited(
        Navigator.pushNamed(
          context,
          AppRoutes.login,
          arguments: LoginLinkModel(
            role: role,
            phone: '0900000001',
            submit: false,
          ),
        ),
      ),
      child: const Text('Mở đăng nhập'),
    ),
  );
}

Map<String, Object?> get _user => {
  ...meJson['user']! as Map<String, Object?>,
  'appraiser': true,
};

/// Máy chủ giả: ghi lại `as` của mỗi lần đăng nhập SĐT.
FakeServer _server(List<Object?> sent, {int status = 200, String error = ''}) {
  final server = FakeServer()
    ..on('GET /config', configJson)
    ..on('GET /me', {...meJson, 'user': _user})
    ..on('GET /sale/projects', {
      'rows': <Object>[],
      'found': 0,
      'page': 1,
      'pages': 1,
    });
  server.routes['POST /auth/phone'] = (request) {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    sent.add(body['as']);
    if (status != 200) return (status, {'success': false, 'error': error});
    return (
      200,
      ok({
        'registered': true,
        'phone': '0900000001',
        'access_token': 'tok',
        'expires_in': 2592000,
        'user': _user,
      }),
    );
  };
  return server;
}

Future<AppDeps> _open(
  WidgetTester tester,
  FakeServer server, {
  UserRole role = UserRole.appraiser,
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final deps = AppDeps(
    api: server.client(),
    store: FakeSessionStore(),
    location: const FakeLocationService(),
  );
  await deps.session.start();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Material(child: _Opener(role: role)),
      onGenerateRoute: (settings) => buildRoute(deps, settings),
    ),
  );
  await tester.tap(find.text('Mở đăng nhập'));
  await tester.pumpAndSettle();
  expect(find.byType(LoginPage), findsOneWidget);
  return deps;
}

Future<void> _continue(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Tiếp tục'));
  await tester.tap(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ô Thẩm định: gửi as=thamdinh, vào thẳng mục Thẩm định, nhớ ô', (
    tester,
  ) async {
    final sent = <Object?>[];
    final deps = await _open(tester, _server(sent));
    expect(find.textContaining('Đăng nhập thẩm định viên'), findsOneWidget);
    expect(sent, isEmpty, reason: 'chưa bấm Tiếp tục thì chưa gửi');

    await _continue(tester);
    expect(sent, ['thamdinh']);
    expect(deps.session.status, SessionStatus.signedIn);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(AppraisalListPage), findsOneWidget);
    expect(deps.session.lastRole, UserRole.appraiser);
  });

  testWidgets(
    'thẩm định viên đăng nhập ở ô Cộng tác viên: vào như CTV, không mở mục Thẩm định',
    (tester) async {
      final sent = <Object?>[];
      await _open(tester, _server(sent), role: UserRole.ctv);
      expect(find.textContaining('Đăng nhập thẩm định viên'), findsNothing);

      await _continue(tester);
      expect(sent, ['ctv']);
      expect(find.byType(AppraisalListPage), findsNothing);
    },
  );

  testWidgets('đổi sang Cộng tác viên: gửi as=ctv, không mở mục Thẩm định', (
    tester,
  ) async {
    final sent = <Object?>[];
    await _open(tester, _server(sent));

    await tester.tap(find.text('Cộng tác viên'));
    await tester.pump();
    expect(find.textContaining('Đăng nhập thẩm định viên'), findsNothing);
    await _continue(tester);
    expect(sent, ['ctv']);
    expect(find.byType(AppraisalListPage), findsNothing);
  });

  testWidgets('CTV chưa bật quyền: hiện câu báo của máy chủ, ở lại trang', (
    tester,
  ) async {
    const message =
        'Số 0900000001 chưa được bật quyền thẩm định. Liên hệ admin Vua Thầu '
        'hoặc chọn "Cộng tác viên" để đăng nhập.';
    final sent = <Object?>[];
    await _open(tester, _server(sent, status: 409, error: message));

    await _continue(tester);
    expect(sent, ['thamdinh']);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(message), findsWidgets);
  });

  testWidgets('số chưa có tài khoản thẩm định (404): báo, không sang đăng ký', (
    tester,
  ) async {
    const message =
        'Số này chưa có tài khoản thẩm định. Liên hệ admin Vua Thầu.';
    final sent = <Object?>[];
    await _open(tester, _server(sent, status: 404, error: message));

    await _continue(tester);
    expect(find.text(message), findsWidgets);
    expect(find.text('Bạn dùng Vua Thầu với vai trò nào?'), findsNothing);
  });
}
