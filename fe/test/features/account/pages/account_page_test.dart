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
  testWidgets('mở quy tắc thấy số tiền theo cấu hình', (tester) async {
    await _open(tester);

    expect(find.text('Cài đặt tài khoản'), findsOneWidget);
    expect(find.text('Cộng tác viên'), findsWidgets);
    expect(find.text('Vietcombank · ****6789'), findsOneWidget);
    expect(find.textContaining('Vua Thầu Map · phiên bản'), findsOneWidget);

    await tester.tap(find.text('Quy tắc nghiệm thu'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Mỗi căn nhà: 5 ảnh đạt = 35.000đ, từ 6 ảnh = 50.000đ. Dưới 5 ảnh '
        'không gửi được. Có video công trình được cộng thêm 10.000đ.',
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

    expect(find.text('Chưa có, bấm để thêm'), findsOneWidget);
    await tester.tap(find.text('Tài khoản nhận tiền'));
    await tester.pumpAndSettle();
    expect(pushed, ['/account/bank']);
  });

  testWidgets('xoá tài khoản: mở lời giải thích, phải hỏi lại', (tester) async {
    final repository = await _open(tester);

    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Xoá họ tên, số điện thoại, email, tài khoản ngân hàng; không đăng '
        'nhập lại được. Hồ sơ đã nộp và tiền đã trả được giữ dưới tên ẩn '
        'danh để kế toán đối soát.',
      ),
      findsOneWidget,
    );
    final remove = find.text('Xoá vĩnh viễn tài khoản');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('Xoá vĩnh viễn tài khoản?'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá tài khoản').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.calls, ['deleteAccount']);
  });

  testWidgets('đăng xuất phải hỏi lại', (tester) async {
    await _open(tester);

    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng xuất?'), findsOneWidget);
    expect(
      find.text('Lần sau mở app, nhập số điện thoại là vào lại.'),
      findsOneWidget,
    );
  });
}
