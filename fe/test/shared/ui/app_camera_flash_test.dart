import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_camera_flash.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(
        of: find.byType(AppCameraFlash),
        matching: find.byType(FadeTransition),
      ),
    )
    .opacity
    .value;

void main() {
  testWidgets('bấm chụp thì nháy đen một phát rồi tắt', (tester) async {
    Widget app(int count) => MaterialApp(
      theme: AppTheme.dark,
      home: AppCameraFlash(count: count),
    );
    await tester.pumpWidget(app(0));
    expect(_opacity(tester), 0);

    await tester.pumpWidget(app(1));
    expect(_opacity(tester), 1);

    await tester.pumpAndSettle();
    expect(_opacity(tester), 0);
  });
}
