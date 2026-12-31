import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/pages/register_contractor_page.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:buildmap/features/auth/pages/register_personal_page.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_auth_repository.dart';

/// Mở [page] từ một trang "Mở" để thử nút quay lại.
Future<void> _open(
  WidgetTester tester,
  Widget Function(SessionController session) page,
) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = (FakeServer()..on('GET /me', contractorMeJson)).client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => page(session)),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
}

void main() {
  test('SĐT đã có tài khoản vai trò khác: đọc tên để điền sẵn', () {
    final r = PhoneResultModel.fromJson(const {
      'registered': false,
      'phone': '0912345678',
      'name': 'Anh Hai',
    });
    expect(r.session, isNull);
    expect(r.name, 'Anh Hai');
    expect(
      PhoneResultModel.fromJson(const {
        'registered': false,
        'phone': '0912345678',
      }).name,
      isEmpty,
    );
  });

  test('đối số trang đăng ký: nhận cả kiểu cũ chỉ có SĐT', () {
    expect(RegisterArgs.from('0912345678').phone, '0912345678');
    expect(RegisterArgs.from('0912345678').name, isEmpty);
    final args = RegisterArgs.from(
      const RegisterArgs('0912345678', name: 'Anh Hai'),
    );
    expect((args.phone, args.name), ('0912345678', 'Anh Hai'));
    expect(RegisterArgs.from(null).phone, isEmpty);
  });

  testWidgets('đăng ký CTV: điền sẵn tên', (tester) async {
    await _open(
      tester,
      (session) => RegisterPage(
        controller: AuthController(FakeAuthRepository(), session),
        phone: '0912345678',
        name: 'Anh Hai',
      ),
    );
    expect(find.text('Anh Hai'), findsOneWidget);
  });

  testWidgets('đăng ký cá nhân: điền sẵn tên', (tester) async {
    await _open(
      tester,
      (session) => RegisterPersonalPage(
        controller: RegisterPersonalController(
          FakeAuthRepository(),
          session,
          '0912345678',
        ),
        name: 'Anh Hai',
      ),
    );
    expect(find.text('Anh Hai'), findsOneWidget);
  });

  testWidgets(
    'đăng ký doanh nghiệp: điền sẵn tên, chưa nhập gì thêm thì quay lại không hỏi',
    (tester) async {
      await _open(
        tester,
        (session) => RegisterContractorPage(
          controller: RegisterContractorController(
            FakeAuthRepository(),
            session,
          ),
          phone: '0912345678',
          name: 'Anh Hai',
        ),
      );
      expect(find.text('Anh Hai'), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.text('Thoát đăng ký nhà thầu?'), findsNothing);
      expect(find.text('Mở'), findsOneWidget);
    },
  );
}
