import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/pages/register_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_auth_repository.dart';

typedef _Opened = ({FakeAuthRepository repo, AuthController controller});

/// Trang tự huỷ controller khi đóng (route /register tạo controller riêng cho trang).
Future<_Opened> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeAuthRepository();
  final api = (FakeServer()..on('GET /me', meJson)).client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(),
  );
  final controller = AuthController(repo, session);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    RegisterPage(controller: controller, phone: '0912345678'),
              ),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Mở'));
  await tester.pumpAndSettle();
  return (repo: repo, controller: controller);
}

void main() {
  testWidgets('bước 2/2 CTV: họ tên, khu vực; không hỏi lại SĐT', (
    tester,
  ) async {
    final (:repo, controller: _) = await _open(tester);
    expect(find.text('Bước 2/2'), findsOneWidget);
    expect(find.text('Vua Thầu cần vài thông tin'), findsOneWidget);
    expect(find.text('Số điện thoại'), findsNothing);
    expect(find.text('Ngân hàng'), findsNothing);

    await tester.tap(find.text('Bắt đầu dùng'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập họ tên.'), findsOneWidget);
    expect(find.text('Kiểm tra lại các ô báo đỏ.'), findsOneWidget);
    expect(repo.calls, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'Trần B');
    await tester.tap(find.text('Bắt đầu dùng'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['register 0912345678']);
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('Để sau: về trang đầu, không đăng ký', (tester) async {
    final (:repo, :controller) = await _open(tester);
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(find.text('Mở'), findsOneWidget);
    expect(repo.calls, isEmpty);
    // Đóng trang thì controller của trang được huỷ, không rò bộ nhớ.
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });
}
