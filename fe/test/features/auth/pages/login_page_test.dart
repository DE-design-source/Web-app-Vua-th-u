import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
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
        pushed.add(
          '${settings.name} ${switch (settings.arguments) {
            RegisterArgs(:final phone, :final name) when name.isNotEmpty => '$phone $name',
            RegisterArgs(:final phone) => phone,
            final other => other,
          }}',
        );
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
  testWidgets('ô SĐT (+84) và 3 ô vai trò như web, không OTP', (tester) async {
    await _open(tester, FakeAuthRepository());
    expect(find.text('Đăng nhập hoặc tạo tài khoản'), findsOneWidget);
    expect(find.text('+84'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    for (final role in ['Cộng tác viên', 'Nhà thầu', 'Thẩm định viên']) {
      expect(find.text(role), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
    expect(
      find.text(
        'Số điện thoại chỉ dùng để xác thực, không chia sẻ cho bên thứ ba',
      ),
      findsOneWidget,
    );
  });

  testWidgets('chọn ô Nhà thầu / Thẩm định viên: gửi đúng vai trò', (
    tester,
  ) async {
    final repo = FakeAuthRepository(
      replies: {
        UserRole.nhathau: signedInReply,
        UserRole.appraiser: signedInReply,
      },
    );
    await _open(tester, repo);
    await tester.tap(find.text('Nhà thầu'));
    await tester.pump();
    await _submit(tester, '0912345678');
    expect(repo.calls, ['phone 0912345678 nhathau']);

    final repo2 = FakeAuthRepository(
      replies: {UserRole.appraiser: signedInReply},
    );
    await _open(tester, repo2);
    await tester.tap(find.text('Thẩm định viên'));
    await tester.pump();
    expect(find.textContaining('Đăng nhập thẩm định viên'), findsOneWidget);
    await _submit(tester, '0912345678');
    expect(repo2.calls, ['phone 0912345678 thamdinh']);
  });

  testWidgets('gõ số sau +84: gửi dạng 0xxx', (tester) async {
    final repo = FakeAuthRepository(replies: {UserRole.ctv: signedInReply});
    await _open(tester, repo);
    await _submit(tester, '912 345 678');
    expect(repo.calls, ['phone 0912345678 ctv']);
  });

  testWidgets('SĐT chưa có tài khoản: sang bước chọn vai trò', (tester) async {
    final pushed = await _open(tester, FakeAuthRepository());
    await _submit(tester, '0912345678');
    expect(pushed, ['${AppRoutes.registerRole} 0912345678']);
  });

  testWidgets('số đã là CTV, chọn ô Nhà thầu: sang đăng ký kèm tên CTV', (
    tester,
  ) async {
    final pushed = await _open(
      tester,
      FakeAuthRepository(
        replies: {
          UserRole.nhathau: const PhoneResultModel(
            phone: '0912345678',
            session: null,
            name: 'Anh Hai',
          ),
        },
      ),
      role: UserRole.nhathau,
    );
    await _submit(tester, '0912345678');
    expect(pushed, ['${AppRoutes.registerRole} 0912345678 Anh Hai']);
  });

  testWidgets('số của nhà thầu ở ô Cộng tác viên: báo nhầm ô, không tự vào', (
    tester,
  ) async {
    final repo = FakeAuthRepository(
      errors: {
        UserRole.ctv: const ApiException(
          'Số 0900000001 là tài khoản Nhà thầu. Chọn "Nhà thầu" để đăng nhập.',
          status: 409,
        ),
      },
      replies: {UserRole.nhathau: signedInReply},
    );
    final pushed = await _open(tester, repo);
    await _submit(tester, '0900000001');
    expect(repo.calls, ['phone 0900000001 ctv']);
    expect(pushed, isEmpty);
    expect(find.textContaining('là tài khoản Nhà thầu'), findsWidgets);
  });

  testWidgets('nhà thầu đang chờ xác minh: báo chờ, không sang đăng ký', (
    tester,
  ) async {
    final pushed = await _open(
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
    expect(pushed, isEmpty);
  });

  testWidgets('nhà thầu đang xác minh lại (403): ghi chú chờ, không lỗi đỏ', (
    tester,
  ) async {
    const message =
        'Vua Thầu đang xác minh lại hồ sơ nhà thầu của bạn. Xác minh xong, '
        'nhập lại số này để vào.';
    final pushed = await _open(
      tester,
      FakeAuthRepository(
        errors: {UserRole.nhathau: const ApiException(message, status: 403)},
      ),
      role: UserRole.nhathau,
    );
    await _submit(tester, '0912345678');
    expect(
      find.text('Vua Thầu đang xác minh hồ sơ nhà thầu của bạn.'),
      findsOneWidget,
    );
    expect(find.text(message), findsNothing);
    expect(pushed, isEmpty);
  });

  testWidgets('gõ 84 kèm số (11 số): không thành +8484', (tester) async {
    final repo = FakeAuthRepository(replies: {UserRole.ctv: signedInReply});
    await _open(tester, repo);
    await _submit(tester, '84912345678');
    expect(repo.calls, ['phone 0912345678 ctv']);
  });

  testWidgets('SĐT sai: báo dưới ô, không gọi máy chủ', (tester) async {
    final repo = FakeAuthRepository();
    await _open(tester, repo);
    await _submit(tester, '123');
    expect(find.textContaining('Số điện thoại chưa đúng'), findsOneWidget);
    expect(find.text('Kiểm tra lại các ô báo đỏ.'), findsOneWidget);
    expect(repo.calls, isEmpty);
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

  testWidgets('không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, FakeAuthRepository());
    expect(tester.takeException(), isNull);
  });
}
