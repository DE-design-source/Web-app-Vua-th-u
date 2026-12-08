import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_camera_stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  home: Material(child: Center(child: child)),
);

void main() {
  const lines = [
    'Chủ Nhật, 22 Tháng 11, 2026 08:19',
    '23 Trần Bạch Đằng, TP. HCM',
    '10.782714°N, 106.719365°E',
  ];

  testWidgets('có tên công ty: tên bên trái các dòng', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppCameraStamp(
          lines: lines,
          brand: AppCameraBrandName('Smartcons Tech'),
        ),
      ),
    );
    for (final line in lines) {
      expect(find.text(line), findsOneWidget);
    }
    final name = tester.getTopLeft(find.text('Smartcons Tech'));
    final first = tester.getTopLeft(find.text(lines.first));
    expect(name.dx, lessThan(first.dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('không có tên công ty: chỉ các dòng', (tester) async {
    await tester.pumpWidget(_wrap(const AppCameraStamp(lines: lines)));
    expect(find.text(lines[1]), findsOneWidget);
    expect(find.byType(AppCameraBrandName), findsNothing);
  });
}
