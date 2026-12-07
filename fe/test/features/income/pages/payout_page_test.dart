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
}
