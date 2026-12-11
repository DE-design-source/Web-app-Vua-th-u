import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/pages/payout_page.dart';
import 'package:buildmap/shared/layout/app_viewer_frame.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_income_repository.dart';

Future<void> _open(WidgetTester tester, FakeIncomeRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PayoutPage(
        controller: IncomeController<PayoutDetailModel>(
          () => repository.payout(3),
        ),
        repository: repository,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('phiếu chi như app cũ: mã, đã nhận, thông tin chuyển khoản', (
    tester,
  ) async {
    final repository = FakeIncomeRepository(incomeJson())
      ..payoutExtra = {'ctv_bank': 'Vietcombank · 0123456789 · NGUYEN A'};
    await _open(tester, repository);

    expect(find.text('PC-00003'), findsOneWidget);
    expect(find.text('BẠN ĐÃ NHẬN'), findsOneWidget);
    expect(find.text('Đã chuyển khoản'), findsOneWidget);
    expect(find.text('210.000đ'), findsOneWidget);
    expect(find.text('0 hồ sơ'), findsWidgets);
    expect(find.text('Tài khoản nhận'), findsOneWidget);
    expect(find.text('Vietcombank · 0123456789 · NGUYEN A'), findsOneWidget);
    expect(find.text('Mã giao dịch'), findsOneWidget);
    expect(find.text('FT1'), findsOneWidget);
    expect(find.text('Kế toán chuyển'), findsOneWidget);
    expect(find.text('Kế toán'), findsOneWidget);
    expect(find.text('Ảnh biên lai'), findsOneWidget);
    expect(
      find.textContaining('Kế toán chưa gửi ảnh biên lai'),
      findsOneWidget,
    );
    expect(find.text('Hồ sơ được trả lần này'), findsOneWidget);
  });

  testWidgets('có biên lai: ảnh bấm để phóng to; hồ sơ có địa chỉ, số ảnh', (
    tester,
  ) async {
    final repository = FakeIncomeRepository(incomeJson())
      ..payoutExtra = {'has_receipt': true, 'receipt_version': 'abc'}
      ..payoutRows = [
        {
          'id': 12,
          'address': '12 Lê Lợi, Đà Nẵng',
          'amount': 50000,
          'cover_id': 101,
          'photos_total': 6,
          'photos_valid': 5,
        },
      ];
    await _open(tester, repository);

    final photo = find.byWidgetPredicate(
      (w) => w is AppPhoto && w.label == 'Ảnh biên lai',
    );
    final receipt = tester.widget<AppPhoto>(photo);
    expect(receipt.source?.url, 'http://test/batches/3/receipt?v=abc');
    expect(find.text('Bấm để xem rõ'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(find.byType(AppViewerFrame), findsOneWidget);
    expect(find.text('Biên lai PC-00003'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('12 Lê Lợi, Đà Nẵng'), 200);
    expect(find.text('HS-00012  5/6 ảnh đạt'), findsOneWidget);
    expect(find.text('50.000đ'), findsOneWidget);
    expect(find.text('1 hồ sơ'), findsWidgets);
  });

  testWidgets('phiếu gộp nhiều CTV: tổng tiền là phần của mình', (
    tester,
  ) async {
    final repository = FakeIncomeRepository(incomeJson())..payoutTotal = 70000;
    await _open(tester, repository);

    expect(find.text('70.000đ'), findsOneWidget);
    expect(find.text('210.000đ'), findsNothing);
  });

  test('thiếu total ngoài cùng thì dùng tổng của phiếu', () {
    final detail = PayoutDetailModel.fromJson({
      'batch': {
        'id': 3,
        'created_at': '2026-12-01T09:00:00+07:00',
        'ref': '',
        'house_count': 1,
        'total': 50000,
      },
      'rows': <Object>[],
      'adjustments': <Object>[],
    });
    expect(detail.total, 50000);
    expect(detail.payout.hasReceipt, isFalse);
  });
}
