import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_frame.dart';
import 'package:buildmap/shared/ui/app_camera_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _preview = Key('preview');

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('ảnh xem trước 3:4 hiện đủ khung, không phóng cho kín, sát đáy', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppCameraPreviewBox(
        aspectRatio: 3 / 4,
        preview: ColoredBox(key: _preview, color: Color(0x00000000)),
        grid: true,
      ),
    );
    final box = tester.getRect(find.byKey(_preview));
    expect(box.width, 400);
    expect(box.height, closeTo(400 * 4 / 3, 0.01));
    expect(box.bottom, 800);
    expect(tester.getRect(find.byType(AppCameraGrid)), box);
  });

  testWidgets('khung ngắm nằm dưới dải đầu, không bị dải che', (tester) async {
    await _pump(
      tester,
      const AppCameraViewport(
        viewfinder: SizedBox.expand(key: _preview),
        overlays: [],
      ),
    );
    final box = tester.getRect(find.byKey(_preview));
    expect(box.top, AppSize.header + AppSpace.s2);
    expect(box.bottom, 800);
  });
}
