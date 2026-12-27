import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_camera_stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  home: Material(child: Center(child: child)),
);

void main() {
  const lines = [
    'Chủ nhật, 22 tháng 11, 2026 08:19',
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

  testWidgets('có dấu góc: dấu ở góc dưới phải, ngang đáy dòng cuối', (
    tester,
  ) async {
    const mark = Key('mark');
    await tester.pumpWidget(
      _wrap(
        const AppCameraStamp(
          lines: lines,
          corner: SizedBox(
            key: mark,
            width: AppSize.icon,
            height: AppSize.icon / 2,
          ),
        ),
      ),
    );
    final corner = tester.getRect(find.byKey(mark));
    final first = tester.getRect(find.text(lines.first));
    final last = tester.getRect(find.text(lines.last));
    expect(corner.left, greaterThan(first.right));
    expect(corner.bottom, moreOrLessEquals(last.bottom, epsilon: 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('logo Vua Thầu trên khung ngắm cao nửa icon', (tester) async {
    await tester.pumpWidget(_wrap(const AppCameraBrandMark()));
    expect(tester.widget<Image>(find.byType(Image)).height, AppSize.icon / 2);
    expect(find.text('100% Chân thực'), findsOneWidget);
  });

  testWidgets('không có tên công ty: chỉ các dòng', (tester) async {
    await tester.pumpWidget(_wrap(const AppCameraStamp(lines: lines)));
    expect(find.text(lines[1]), findsOneWidget);
    expect(find.byType(AppCameraBrandName), findsNothing);
  });
}
