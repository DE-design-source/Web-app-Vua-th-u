import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_camera_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('lưới căn khung phủ kín khung ngắm và không chặn chạm', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: SizedBox(
          width: 300,
          height: 600,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
              const AppCameraGrid(),
            ],
          ),
        ),
      ),
    );
    final paint = find.descendant(
      of: find.byType(AppCameraGrid),
      matching: find.byType(CustomPaint),
    );
    expect(paint, findsOneWidget);
    expect(tester.getSize(paint), tester.getSize(find.byType(Stack).first));
    await tester.tapAt(tester.getCenter(find.byType(AppCameraGrid)));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}
