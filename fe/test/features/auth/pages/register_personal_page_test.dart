import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/session_repository.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/auth/pages/register_personal_page.dart';
import 'package:buildmap/features/auth/register_personal_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_auth_repository.dart';

Future<FakeAuthRepository> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeAuthRepository();
  final api = (FakeServer()..on('GET /me', contractorMeJson)).client();
  final session = SessionController(
    api: api,
    repository: SessionRepository(api),
    store: FakeSessionStore(),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: RegisterPersonalPage(
        controller: RegisterPersonalController(repo, session, '0912345678'),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('màn 4a: đúng chữ của thiết kế', (tester) async {
    await _open(tester);
    expect(find.text('Bước 2/2'), findsOneWidget);
    expect(find.text('Cá nhân'), findsOneWidget);
    expect(find.text('Vua thầu cần vài thông tin'), findsOneWidget);
    expect(find.text('Họ và tên'), findsWidgets);
    expect(find.text('Bạn đang cần gì?'), findsOneWidget);
    expect(find.text('Chọn nhiều'), findsOneWidget);
    for (final need in [
      'Chụp ảnh công trình',
      'Theo dõi công trình',
      'Báo cáo khách hàng',
    ]) {
      expect(find.text(need), findsOneWidget, reason: need);
    }
    expect(find.text('Khu vực'), findsWidgets);
    expect(find.text('Bắt đầu dùng'), findsOneWidget);
    expect(find.text('Để sau'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nhập tên, chọn việc rồi Bắt đầu dùng: gửi tài khoản cá nhân', (
    tester,
  ) async {
    final repo = await _open(tester);
    await tester.enterText(find.byType(TextField), 'Nguyễn Văn A');
    await tester.tap(find.text('Theo dõi công trình'));
    await tester.pump();
    await tester.tap(find.text('Bắt đầu dùng'));
    await tester.pumpAndSettle();
    final input = repo.contractorInput;
    expect(input?.name, 'Nguyễn Văn A');
    expect(input?.needs, ['Theo dõi công trình']);
    expect(input?.personal, isTrue);
  });

  testWidgets('Bắt đầu dùng khi chưa nhập tên: báo dưới ô, không gửi', (
    tester,
  ) async {
    final repo = await _open(tester);
    await tester.tap(find.text('Bắt đầu dùng'));
    await tester.pumpAndSettle();
    expect(find.text('Nhập họ tên.'), findsOneWidget);
    expect(repo.contractorInput, isNull);
  });

  testWidgets('Để sau: gửi không kèm thông tin', (tester) async {
    final repo = await _open(tester);
    await tester.enterText(find.byType(TextField), 'Nguyễn Văn A');
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    expect(repo.contractorInput?.name, '');
    expect(repo.contractorInput?.personal, isTrue);
  });

  testWidgets('không tràn ở 360 khi cỡ chữ 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester);
    expect(tester.takeException(), isNull);
  });
}
