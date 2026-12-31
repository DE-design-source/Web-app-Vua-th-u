import 'dart:async';
import 'dart:convert';

import 'package:buildmap/app/app.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_gate.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/app/contractor_shell.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/features/auth/pages/register_contractor_page.dart';
import 'package:buildmap/features/auth/pages/role_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/fake_auth_repository.dart' show contractorMeJson;
import '../features/contractor/contractor_json.dart';
import '../features/contractor/fake_contractor_settings_store.dart';
import '../support/fakes.dart';

Future<FakeSessionStore> _open(
  WidgetTester tester,
  FakeServer server, {
  String? token,
  String role = '',
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = FakeSessionStore(token: token, role: role);
  await tester.pumpWidget(
    BuildMapApp(
      deps: AppDeps(
        api: server.client(),
        store: store,
        location: const FakeLocationService(),
        contractorSettings: FakeContractorSettingsStore(),
        ntAutoCapture: false,
      ),
    ),
  );
  await _pumpFrames(tester);
  await _closeCapture(tester);
  return store;
}

/// Khung ngắm có hiệu ứng lặp nên không chờ settle được khi máy ảnh đang mở.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator).first);

/// Khách vào app thì máy ảnh tự mở: đóng để thao tác trên khung khách.
Future<void> _closeCapture(WidgetTester tester) async {
  if (find.byType(CapturePage).evaluate().isEmpty) return;
  _navigator(tester).pop();
  await tester.pumpAndSettle();
}

Future<void> _tapContinue(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tiếp tục'));
}

Future<void> _openLogin(WidgetTester tester) async {
  unawaited(_navigator(tester).pushNamed(AppRoutes.login));
  await tester.pumpAndSettle();
}

FakeServer _contractorServer() => FakeServer()
  ..on('GET /config', configJson)
  ..on('GET /me', contractorMeJson)
  ..on('GET /nt/home', ntHomeJson())
  ..on('GET /nt/explore', {'items': <Object>[]});

Map<String, Object?> _signedIn() => {
  'registered': true,
  'phone': '0900000001',
  'access_token': 'tok',
  'expires_in': 2592000,
  'user': contractorMeJson['user'],
};

/// SĐT nhà thầu: gửi vai trò khác thì máy chủ báo 409 gợi ý "Nhà thầu"; trả về các body đã gửi.
List<Object?> _wrongRoleServer(FakeServer server) {
  final bodies = <Object?>[];
  server.routes['POST /auth/phone'] = (request) {
    final body = jsonDecode(request.body) as Map<String, Object?>;
    bodies.add(body);
    return body['as'] == 'nhathau'
        ? (200, ok(_signedIn()))
        : (
            409,
            error(
              'Số 0900000001 là tài khoản Nhà thầu. '
              'Chọn "Nhà thầu" để đăng nhập.',
            ),
          );
  };
  return bodies;
}

void _expectContractorShell() {
  expect(find.byType(ContractorShell), findsOneWidget);
  expect(find.byType(HomeShell), findsNothing);
  for (final label in ['Dự án', 'Chụp ảnh', 'Khám phá', 'Bản đồ']) {
    expect(find.text(label), findsWidgets);
  }
}

void main() {
  testWidgets('chưa đăng nhập: vào khung khách, tự mở máy ảnh', (tester) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = FakeServer()..on('GET /config', configJson);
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
    expect(find.byType(LoginPage), findsNothing);
    await _closeCapture(tester);
    expect(find.byKey(const ValueKey('guest')), findsOneWidget);
    expect(find.text('Chụp ảnh'), findsOneWidget);
    expect(server.calls, isNot(contains('GET /ctv/home')));
  });

  testWidgets('link web có vai trò, chưa có SĐT: mở trang đăng nhập 1 lần', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final deps = AppDeps(
      api: (FakeServer()..on('GET /config', configJson)).client(),
      store: FakeSessionStore(),
      location: const FakeLocationService(),
    );
    await deps.session.start();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppGate(
          deps: deps,
          link: const LoginLinkModel(role: UserRole.nhathau),
        ),
        onGenerateRoute: (settings) => buildRoute(deps, settings),
      ),
    );
    await _pumpFrames(tester);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Đăng nhập hoặc tạo tài khoản'), findsOneWidget);
    expect(find.text('Bạn là'), findsNothing);
    // Vào bằng link: không tự mở máy ảnh dưới trang đăng nhập.
    expect(find.byType(CapturePage, skipOffstage: false), findsNothing);
    expect(deps.guestAutoCapture, isFalse);
    _navigator(tester).pop();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(CapturePage), findsNothing);
    expect(_navigator(tester).canPop(), isFalse);
    expect(find.byKey(const ValueKey('guest')), findsOneWidget);
  });

  testWidgets('số nhà thầu nhập ở ô Cộng tác viên: báo nhầm ô, không tự vào '
      'khung nhà thầu', (tester) async {
    final server = _contractorServer();
    final bodies = _wrongRoleServer(server);
    final store = await _open(tester, server);
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '0900000001');
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(bodies, [
      {'phone': '0900000001', 'as': 'ctv'},
    ]);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ContractorShell), findsNothing);
    expect(store.token, isNot('tok'));
  });

  testWidgets('nhà thầu vừa đăng nhập: vào Trang chủ, không tự mở máy ảnh', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final server = _contractorServer()..on('POST /auth/phone', _signedIn());
    final deps = AppDeps(
      api: server.client(),
      store: FakeSessionStore(),
      location: const FakeLocationService(),
      contractorSettings: FakeContractorSettingsStore(),
    );
    await tester.pumpWidget(BuildMapApp(deps: deps));
    await _pumpFrames(tester);
    await _closeCapture(tester);
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '0900000001');
    await _tapContinue(tester);
    await _pumpFrames(tester);
    _expectContractorShell();
    expect(deps.ntAutoCapture, isFalse);
    expect(find.byType(ContractorCapturePage), findsNothing);
  });

  testWidgets('đã có token nhà thầu: mở thẳng khung nhà thầu', (tester) async {
    await _open(tester, _contractorServer(), token: 'tok', role: 'nhathau');
    _expectContractorShell();
    await tester.tap(find.text('Khám phá'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('nhớ vai trò lần trước: gửi luôn vai trò nhà thầu, 1 lần', (
    tester,
  ) async {
    final server = _contractorServer();
    final bodies = _wrongRoleServer(server);
    await _open(tester, server, role: 'nhathau');
    await _openLogin(tester);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Bạn là'), findsNothing);
    // Ô có sẵn "+84 ": gõ thiếu số 0 vẫn thành 0900000001.
    await tester.enterText(find.byType(TextField), '900000001');
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(bodies, [
      {'phone': '0900000001', 'as': 'nhathau'},
    ]);
    _expectContractorShell();
  });

  testWidgets('nhớ ô Cộng tác viên, số của nhà thầu: bấm ô Nhà thầu mới vào', (
    tester,
  ) async {
    final server = _contractorServer();
    final bodies = _wrongRoleServer(server);
    final store = await _open(tester, server, role: 'ctv');
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '0900000001');
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(bodies, hasLength(1));
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.tap(find.text('Nhà thầu'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '0900000001');
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(bodies.last, {'phone': '0900000001', 'as': 'nhathau'});
    _expectContractorShell();
    expect(store.role, 'nhathau');
  });

  testWidgets(
    'link web nhà thầu có SĐT: tự đăng nhập, đăng xuất không gửi lại',
    (tester) async {
      tester.view.physicalSize = const Size(360, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bodies = <Object?>[];
      final server = _contractorServer();
      server.routes['POST /auth/phone'] = (request) {
        bodies.add(jsonDecode(request.body));
        return (200, ok(_signedIn()));
      };
      final deps = AppDeps(
        api: server.client(),
        store: FakeSessionStore(),
        location: const FakeLocationService(),
        contractorSettings: FakeContractorSettingsStore(),
        ntAutoCapture: false,
      );
      await deps.session.start();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AppGate(
            deps: deps,
            link: const LoginLinkModel(
              role: UserRole.nhathau,
              phone: '0900000001',
            ),
          ),
          onGenerateRoute: (settings) => buildRoute(deps, settings),
        ),
      );
      await _pumpFrames(tester);
      await tester.pumpAndSettle();
      expect(bodies, [
        {'phone': '0900000001', 'as': 'nhathau'},
      ]);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(CapturePage), findsNothing);
      _expectContractorShell();
      await deps.session.signOut();
      await _pumpFrames(tester);
      expect(
        find.byKey(const ValueKey('guest'), skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byType(LoginPage), findsNothing);
      expect(bodies, hasLength(1));
    },
  );

  testWidgets('nhà thầu chưa có tài khoản: mở trang đăng ký trong app', (
    tester,
  ) async {
    final server = _contractorServer()
      ..on('POST /auth/phone', {
        'registered': false,
        'phone': '0912345678',
        'nt_pending': false,
        'user': null,
        'access_token': '',
      });
    server.routes['GET /geo/divisions'] = (_) => (200, <Object>[]);
    await _open(tester, server, role: 'nhathau');
    await _openLogin(tester);
    await tester.enterText(find.byType(TextField), '0912345678');
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(find.byType(RolePage), findsOneWidget);
    expect(find.text('Bước 1/2'), findsOneWidget);
    // Chưa chọn vai trò: Tiếp tục bị khoá.
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(find.byType(RolePage), findsOneWidget);
    await tester.tap(find.text('Doanh nghiệp'));
    await tester.pumpAndSettle();
    await _tapContinue(tester);
    await tester.pumpAndSettle();
    expect(find.byType(RegisterContractorPage), findsOneWidget);
    expect(find.text('Hồ sơ nhà thầu'), findsOneWidget);
    // SĐT đã nhập ở trang đăng nhập được mang sang, không hỏi lại.
    expect(
      tester
          .widget<RegisterContractorPage>(find.byType(RegisterContractorPage))
          .phone,
      '0912345678',
    );
    expect(find.text('Số điện thoại'), findsNothing);
  });
}
