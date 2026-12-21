import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../dossier_page_harness.dart';

/// Bấm số tiền ở trang hồ sơ: bảng cách tính như web (slide 5, 19/12/2026).
void main() {
  Future<void> tapMoney(WidgetTester tester) async {
    final money = find.descendant(
      of: find
          .ancestor(
            of: find.text('Tiền dự kiến'),
            matching: find.byWidgetPredicate(
              (w) => '${w.runtimeType}' == 'Column',
            ),
          )
          .first,
      matching: find.textContaining('đ'),
    );
    await tester.ensureVisible(money.last);
    await tester.pumpAndSettle();
    await tester.tap(money.last);
    await tester.pumpAndSettle();
  }

  testWidgets('hiện từng dòng, tổng và ngày bảng giá', (tester) async {
    final repo = await openDossierPage(tester);
    await tapMoney(tester);
    expect(repo.calls, contains('price'));
    expect(find.text('Đủ 5 ảnh đạt'), findsOneWidget);
    expect(find.text('+10.000đ'), findsOneWidget);
    expect(find.text('-5.000đ'), findsOneWidget);
    expect(find.text('Tổng'), findsOneWidget);
    expect(
      find.text('Theo bảng giá Cấu hình áp dụng ngày 04/12/2026'),
      findsOneWidget,
    );
  });

  testWidgets('máy chủ lỗi: báo câu lỗi trong bảng', (tester) async {
    final repo = await openDossierPage(tester);
    repo.nextError = const ApiException('Mất mạng');
    await tapMoney(tester);
    expect(find.text('Mất mạng'), findsOneWidget);
  });
}
