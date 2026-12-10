import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('zoom tùy ý 2.7: nút 2 hiện "2.7x", bấm thì về mức 2', (
    tester,
  ) async {
    final picked = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: AppCameraZoomRail(
            levels: const [1, 2, 3, 5],
            selected: 2.7,
            onSelect: picked.add,
          ),
        ),
      ),
    );
    expect(find.text('2.7x'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsNothing);
    await tester.tap(find.text('2.7x'));
    expect(picked, [2]);
  });
}
