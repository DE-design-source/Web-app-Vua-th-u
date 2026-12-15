import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/account/account_controller.dart';
import 'package:buildmap/features/account/pages/account_page.dart';
import 'package:buildmap/features/account/pages/bank_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_account_repository.dart';

Future<SessionController> _session() async {
  final api = signedInServer().client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(token: 'tok'),
  );
  await session.start();
  return session;
}

/// Trang ngân hàng mở từ một trang khác, để Lưu xong đóng lại được.
Future<void> _openBank(WidgetTester tester, FakeAccountRepository repo) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final session = await _session();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => BankPage(
                  controller: AccountController(repo, session),
                  banks: const ['Vietcombank'],
                ),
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
}

Future<void> _fillBank(WidgetTester tester) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Vietcombank').last);
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).at(0), '0123456789');
  await tester.enterText(find.byType(TextField).at(1), 'NGUYEN A');
  await tester.tap(find.text('Lưu tài khoản'));
  await tester.pumpAndSettle();
}

Future<FakeAccountRepository> _openAccount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final session = await _session();
  final repo = FakeAccountRepository();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: AccountPage(
        session: session,
        controller: AccountController(repo, session),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('lưu tài khoản nhận tiền xong thì báo đã lưu', (tester) async {
    final repo = FakeAccountRepository();
    await _openBank(tester, repo);
    await _fillBank(tester);
    expect(repo.calls, ['saveBank Vietcombank']);
    expect(find.text('Đã lưu tài khoản nhận tiền.'), findsOneWidget);
  });

  testWidgets('lưu thiếu ô thì báo kiểm tra ô báo đỏ', (tester) async {
    final repo = FakeAccountRepository();
    await _openBank(tester, repo);
    await tester.tap(find.text('Lưu tài khoản'));
    await tester.pumpAndSettle();
    expect(repo.calls, isEmpty);
    expect(
      find.text('Chưa lưu được, kiểm tra lại các ô báo đỏ.'),
      findsOneWidget,
    );
  });

  testWidgets('máy chủ lỗi khi lưu thì báo câu lỗi', (tester) async {
    final repo = FakeAccountRepository()
      ..failWith = const ApiException.network();
    await _openBank(tester, repo);
    await _fillBank(tester);
    // Câu lỗi hiện cả trong trang và trong câu báo nổi.
    expect(find.text(const ApiException.network().message), findsNWidgets(2));
  });

  testWidgets('xoá tài khoản lỗi thì báo câu lỗi', (tester) async {
    final repo = await _openAccount(tester);
    repo.failWith = const ApiException('Còn hồ sơ đang chờ duyệt.');
    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Còn hồ sơ đang chờ duyệt.'), findsNWidgets(2));
  });

  testWidgets('đăng xuất thì báo đã đăng xuất', (tester) async {
    await _openAccount(tester);
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng xuất').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Đã đăng xuất.'), findsOneWidget);
  });
}
