import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_auth_repository.dart';

Future<List<String>> _open(
  WidgetTester tester,
  FakeAuthRepository repo, {
  UserRole? role,
  String ntForm = 'https://form.example/nt',
  String initialPhone = '',
  bool autoSubmit = false,
}) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = FakeServer().client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(),
  );
  final controller = AuthController(repo, session, role: role);
  addTearDown(controller.dispose);
  final pushed = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: LoginPage(
        controller: controller,
        ntForm: ntForm,
        initialPhone: initialPhone,
        autoSubmit: autoSubmit,
      ),
      onGenerateRoute: (settings) {
        pushed.add('${settings.name} ${settings.arguments}');
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await tester.pumpAndSettle();
  return pushed;
}

Future<void> _submit(WidgetTester tester, String phone) async {
  await tester.enterText(find.byType(TextField), phone);
  await tester.tap(find.text('Tiếp tục'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('chưa chọn vai trò: chỉ có hai ô, chưa có ô SĐT', (tester) async {
    await _open(tester, FakeAuthRepository());
    expect(find.text('Bạn là'), findsOneWidget);
    expect(find.text('Cộng tác viên'), findsOneWidget);
    expect(find.text('Nhà thầu'), findsOneWidget);
    expect(find.text('Chọn 1 trong 2 ô trên để tiếp tục.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('chọn Nhà thầu: hiện gợi ý số Vua Thầu đã cấp', (tester) async {
    await _open(tester, FakeAuthRepository());
    await tester.tap(find.text('Nhà thầu'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Dùng số điện thoại Vua Thầu đã cấp'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cộng tác viên'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Chưa có tài khoản thì app chuyển sang đăng ký'),
      findsOneWidget,
    );
  });

  testWidgets('CTV chưa có tài khoản: sang trang đăng ký', (tester) async {
    final pushed = await _open(
      tester,
      FakeAuthRepository(),
      role: UserRole.ctv,
    );
    await _submit(tester, '0912345678');
    expect(pushed, ['${AppRoutes.register} 0912345678']);
  });

  testWidgets(
    'nhà thầu chưa có tài khoản: nút đăng ký trong app và link Lark',
    (tester) async {
      final opened = <String>[];
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(launcher, (call) async {
        final args = call.arguments as Map<Object?, Object?>;
        opened.add('${args['url']}');
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
      final pushed = await _open(
        tester,
        FakeAuthRepository(),
        role: UserRole.nhathau,
      );
      await _submit(tester, '0912345678');
      expect(find.text('Số này chưa có tài khoản nhà thầu.'), findsOneWidget);
      expect(pushed, isEmpty);
      const lark = 'Hoặc điền form đăng ký nhà thầu (Lark)';
      await tester.ensureVisible(find.text(lark));
      await tester.pumpAndSettle();
      await tester.tap(find.text(lark));
      await tester.pumpAndSettle();
      expect(opened, ['https://form.example/nt']);
      await tester.tap(find.text('Đăng ký nhà thầu trong app'));
      await tester.pumpAndSettle();
      expect(pushed, ['${AppRoutes.registerContractor} 0912345678']);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0912345679');
      await tester.pumpAndSettle();
      expect(find.text('Số này chưa có tài khoản nhà thầu.'), findsNothing);
    },
  );

  testWidgets('nhà thầu đang chờ xác minh: không có nút đăng ký', (
    tester,
  ) async {
    await _open(
      tester,
      FakeAuthRepository(
        replies: {
          UserRole.nhathau: const PhoneResultModel(
            phone: '0912345678',
            session: null,
            ntPending: true,
          ),
        },
      ),
      role: UserRole.nhathau,
    );
    await _submit(tester, '0912345678');
    expect(
      find.text('Vua Thầu đang xác minh hồ sơ nhà thầu của bạn.'),
      findsOneWidget,
    );
    expect(find.textContaining('bạn nhập lại số này để vào'), findsOneWidget);
    expect(find.text('Đăng ký nhà thầu trong app'), findsNothing);
    expect(find.textContaining('(Lark)'), findsNothing);
  });

  testWidgets('chưa cấu hình form Lark: vẫn có nút đăng ký trong app', (
    tester,
  ) async {
    await _open(
      tester,
      FakeAuthRepository(),
      role: UserRole.nhathau,
      ntForm: '',
    );
    await _submit(tester, '0912345678');
    expect(find.text('Đăng ký nhà thầu trong app'), findsOneWidget);
    expect(find.textContaining('(Lark)'), findsNothing);
  });

  testWidgets('link web có vai trò và SĐT: tự đăng nhập', (tester) async {
    final repo = FakeAuthRepository(replies: {UserRole.nhathau: signedInReply});
    await _open(
      tester,
      repo,
      role: UserRole.nhathau,
      initialPhone: '0900000001',
      autoSubmit: true,
    );
    expect(repo.calls, ['phone 0900000001 nhathau']);
  });

  testWidgets('không có cờ tự đăng nhập: chờ bấm Tiếp tục', (tester) async {
    final repo = FakeAuthRepository();
    await _open(
      tester,
      repo,
      role: UserRole.nhathau,
      initialPhone: '0900000001',
    );
    expect(repo.calls, isEmpty);
  });

  testWidgets('chọn nhầm vai trò: bấm chuyển là gửi lại với vai trò đúng', (
    tester,
  ) async {
    final repo = FakeAuthRepository(
      errors: {
        UserRole.ctv: const ApiException(
          'Số 0900000001 là tài khoản Nhà thầu. Chọn "Nhà thầu" để đăng nhập.',
          status: 409,
        ),
      },
    );
    await _open(tester, repo, role: UserRole.ctv);
    await _submit(tester, '0900000001');
    expect(find.textContaining('là tài khoản Nhà thầu'), findsOneWidget);
    await tester.ensureVisible(find.text('Chuyển sang Nhà thầu và đăng nhập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyển sang Nhà thầu và đăng nhập'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['phone 0900000001 ctv', 'phone 0900000001 nhathau']);
    expect(find.text('Số này chưa có tài khoản nhà thầu.'), findsOneWidget);
    expect(find.text('Chuyển sang Nhà thầu và đăng nhập'), findsNothing);
  });

  testWidgets('không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, FakeAuthRepository(), role: UserRole.nhathau);
    expect(tester.takeException(), isNull);
  });
}
