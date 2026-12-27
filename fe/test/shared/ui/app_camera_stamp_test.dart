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

  testWidgets('nhà thầu chưa có logo: tên công ty ở góc dưới phải', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppCameraStamp(
          lines: lines,
          corner: AppCameraBrandName('Smartcons Tech'),
        ),
      ),
    );
    for (final line in lines) {
      expect(find.text(line), findsOneWidget);
    }
    final name = tester.getRect(find.text('Smartcons Tech'));
    final last = tester.getRect(find.text(lines.last));
    expect(name.left, greaterThan(last.right));
    expect(name.bottom, moreOrLessEquals(last.bottom, epsilon: 0.5));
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

  testWidgets('logo Vua Thầu trên khung ngắm: logo và chữ còn một nửa', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const AppCameraBrandMark()));
    expect(tester.widget<Image>(find.byType(Image)).height, AppSize.icon / 2);
    final caption = tester.widget<Text>(find.text('100% Chân thực'));
    expect(caption.style?.fontSize, AppFont.xs / 2);
  });

  testWidgets('không có góc: chỉ các dòng', (tester) async {
    await tester.pumpWidget(_wrap(const AppCameraStamp(lines: lines)));
    expect(find.text(lines[1]), findsOneWidget);
    expect(find.byType(AppCameraBrandName), findsNothing);
  });
}
