import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_account_repository.dart';

const Map<String, Object?> _bank = {
  'name': 'Vietcombank',
  'no': '0123456789',
  'owner': 'NGUYEN A',
};

Future<FakeAccountRepository> _open(
  WidgetTester tester, {
  Map<String, Object?>? bank = _bank,
  List<String>? pushed,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = signedInServer()..on('GET /me', {...meJson, 'bank': bank});
  final api = server.client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  final repository = FakeAccountRepository();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AccountPage(
        session: session,
        controller: AccountController(repository, session),
      ),
      onGenerateRoute: (settings) {
        pushed?.add(settings.name ?? '');
        return MaterialPageRoute<void>(builder: (_) => const SizedBox());
      },
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('mở trang thì lấy lại tiền, ngân hàng mới nhất', (tester) async {
    final server = signedInServer()
      ..on('GET /me', {
        ...meJson,
        'money': {...moneyJson, 'owed': 0},
      });
    final api = server.client();
    final session = SessionController(
      api: api,
      repository: SessionRepository(api),
      store: FakeSessionStore(token: 'tok'),
    );
    await session.start();
    server.on('GET /me', {...meJson, 'bank': _bank});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AccountPage(
          session: session,
          controller: AccountController(FakeAccountRepository(), session),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(session.me?.money.owed, 175000);
    expect(find.text('Vietcombank · ****6789'), findsOneWidget);
  });

  testWidgets('mở quy tắc thấy số tiền theo cấu hình', (tester) async {
    await _open(tester);

    expect(find.text('Cộng tác viên'), findsWidgets);
    expect(find.text('Vietcombank · ****6789'), findsOneWidget);
    expect(find.textContaining('Vua Thầu Map · phiên bản'), findsOneWidget);

    await tester.tap(find.text('Quy tắc nghiệm thu'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Mỗi căn nhà: 5 ảnh đạt = 35.000đ, từ 6 ảnh = 50.000đ. Có 1 ảnh đạt là gửi '
        'duyệt được, dưới 5 ảnh chưa được trả tiền. Có video công trình được cộng thêm 10.000đ.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Kế toán chuyển khoản gộp khi bạn có từ 5 hồ sơ đã duyệt.'),
      findsOneWidget,
    );
  });

  testWidgets('mở tài khoản nhận tiền thấy câu liên hệ admin', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Tài khoản nhận tiền'));
    await tester.pumpAndSettle();
    expect(find.text('NGUYEN A'), findsOneWidget);
    expect(find.textContaining('liên hệ admin Vua Thầu'), findsOneWidget);
  });

  testWidgets('chưa có tài khoản nhận tiền thì mở trang thêm', (tester) async {
    final pushed = <String>[];
    await _open(tester, bank: null, pushed: pushed);

    expect(find.text('Tài khoản nhận tiền'), findsNothing);
    await tester.tap(find.text('Thêm tài khoản nhận tiền'));
    await tester.pumpAndSettle();
    expect(pushed, ['/account/bank']);
  });

  testWidgets('xoá tài khoản phải hỏi lại', (tester) async {
    final repository = await _open(tester);

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Xóa tài khoản?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa tài khoản'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.calls, ['deleteAccount']);
  });

  testWidgets('đăng xuất phải hỏi lại', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất?'), findsOneWidget);
  });
}
