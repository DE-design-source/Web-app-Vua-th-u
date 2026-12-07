import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/widgets/form_pick_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const wards = ['Phường Tân Khánh', 'Xã An Khánh Đông', 'Phường An Khánh'];

  test('lọc không dấu, khớp trọn từ xếp trước', () {
    expect(filterPlaces(wards, 'an khanh'), [
      'Phường An Khánh',
      'Xã An Khánh Đông',
      'Phường Tân Khánh',
    ]);
    expect(filterPlaces(wards, '  '), wards);
    expect(filterPlaces(wards, 'xyz'), isEmpty);
  });

  testWidgets('bảng chọn: gõ để lọc, chọn thì trả mục đã chọn', (tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => picked = await showFormPickSheet(
                  context,
                  title: 'Phường / Xã · Đà Nẵng',
                  items: wards,
                  hint: 'Tìm phường, xã',
                ),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    expect(find.text('Phường / Xã · Đà Nẵng'), findsOneWidget);
    expect(find.text('Tìm phường, xã'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();
    expect(find.text('Không có kết quả.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tan');
    await tester.pump();
    expect(find.text('Phường An Khánh'), findsNothing);
    await tester.tap(find.text('Phường Tân Khánh'));
    await tester.pumpAndSettle();
    expect(picked, 'Phường Tân Khánh');
  });
}
