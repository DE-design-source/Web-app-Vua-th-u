import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_map_pin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('ghim giống web: tỉ lệ 32x42, có nhãn đọc màn hình', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppMapPin(color: Color(0xFFF5B301), label: 'Công trình A'),
    );
    final size = tester.getSize(find.byType(CustomPaint).last);
    expect(size.height / size.width, closeTo(42 / 32, 0.01));
    expect(find.bySemanticsLabel('Công trình A'), findsOneWidget);
  });

  testWidgets('ghim bấm được có vùng chạm 48 và gọi onTap', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      AppMapPin(
        color: const Color(0xFF1A56DB),
        label: 'Công trình của tôi: A',
        onTap: () => taps++,
      ),
    );
    final box = tester.getSize(find.byType(GestureDetector).first);
    expect(box.width, greaterThanOrEqualTo(48));
    expect(box.height, greaterThanOrEqualTo(48));
    await tester.tap(find.bySemanticsLabel('Công trình của tôi: A'));
    expect(taps, 1);
  });
}
