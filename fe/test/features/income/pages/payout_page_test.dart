import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/income/income_controller.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/pages/payout_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fake_income_repository.dart';

void main() {
  testWidgets('phiếu chi hiện tổng tiền, ngày, mã giao dịch', (tester) async {
    final repository = FakeIncomeRepository(incomeJson());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PayoutPage(
          controller: IncomeController<PayoutDetailModel>(
            () => repository.payout(3),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Phiếu chi'), findsOneWidget);
    expect(find.text('Tổng tiền'), findsOneWidget);
    expect(find.text('210.000đ'), findsOneWidget);
    expect(find.text('Ngày'), findsOneWidget);
    expect(find.text('Mã giao dịch'), findsOneWidget);
    expect(find.text('FT1'), findsOneWidget);
    expect(find.text('Hồ sơ (0)'), findsOneWidget);
  });

  testWidgets('phiếu gộp nhiều CTV: tổng tiền là phần của mình', (
    tester,
  ) async {
    final repository = FakeIncomeRepository(incomeJson())..payoutTotal = 70000;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PayoutPage(
          controller: IncomeController<PayoutDetailModel>(
            () => repository.payout(3),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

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
  });
}
