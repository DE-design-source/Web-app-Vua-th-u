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

  test(
    'cỡ theo mức phóng: nhỏ ở cả nước, đủ cỡ ở đường phố, tăng liền mạch',
    () {
      expect(AppMapScale.pin(3), closeTo(0.55, 1e-9));
      expect(AppMapScale.pin(15), 1);
      expect(AppMapScale.pin(19), 1);
      expect(AppMapScale.cluster(5), closeTo(0.7, 1e-9));
      expect(AppMapScale.cluster(15), 1);
      var last = 0.0;
      for (var z = 4.0; z <= 16; z += 0.25) {
        final v = AppMapScale.pin(z);
        expect(v, greaterThanOrEqualTo(last));
        last = v;
      }
      expect(
        AppMapCluster.diameter(120, 0.7),
        lessThan(AppMapCluster.diameter(120)),
      );
    },
  );

  testWidgets(
    'ghim và cụm thu nhỏ theo hệ số, ghim bấm được vẫn chạm được 48',
    (tester) async {
      await _pump(
        tester,
        AppMapPin(color: const Color(0xFF1A56DB), scale: 0.55, onTap: () {}),
      );
      expect(
        tester.getSize(find.byType(CustomPaint).last).width,
        closeTo(32 * 0.55, 0.01),
      );
      expect(
        tester.getSize(find.byType(GestureDetector).first).width,
        greaterThanOrEqualTo(48),
      );

      await _pump(
        tester,
        const AppMapCluster(count: 12, color: Color(0xFFF5B301), scale: 0.7),
      );
      expect(
        tester.getSize(find.byType(Container).first).width,
        closeTo(48 * 0.7, 0.01),
      );
      expect(find.text('12'), findsOneWidget);
    },
  );
}
