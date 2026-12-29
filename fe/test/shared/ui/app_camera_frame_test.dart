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
  test('cầm dọc thì khung luôn dọc, dù luồng ngang hay đã xoay dọc sẵn', () {
    double? ratio(double stream, {bool landscape = false, bool fill = false}) =>
        appCameraPreviewRatio(stream, landscape: landscape, fill: fill);
    expect(ratio(4 / 3), closeTo(3 / 4, 0.001));
    expect(ratio(3 / 4), closeTo(3 / 4, 0.001));
    expect(ratio(16 / 9), closeTo(9 / 16, 0.001));
    expect(ratio(3 / 4, landscape: true), closeTo(4 / 3, 0.001));
    expect(ratio(16 / 9, landscape: true, fill: true), closeTo(16 / 9, 0.001));
    // Cầm dọc khi chụp (kể cả web Safari iPhone 2160x4096): khung 3:4 như ảnh chụp ra.
    expect(ratio(2160 / 4096, fill: true), closeTo(3 / 4, 0.001));
    expect(ratio(16 / 9, fill: true), closeTo(3 / 4, 0.001));
    expect(ratio(double.nan), isNull);
  });

  testWidgets('không có tỉ lệ: hình phủ kín vùng ngắm, không hở nền', (
    tester,
  ) async {
    await _pump(
      tester,
      const AppCameraPreviewBox(
        aspectRatio: null,
        preview: ColoredBox(key: _preview, color: Color(0x00000000)),
      ),
    );
    expect(
      tester.getRect(find.byKey(_preview)),
      const Rect.fromLTWH(0, 0, 400, 800),
    );
  });

  testWidgets(
    'app Android, iOS: phóng hình cho kín, giữ tỉ lệ, cắt phần thừa',
    (tester) async {
      await _pump(
        tester,
        AppCameraPreviewBox(
          aspectRatio: null,
          preview: appCameraCover(
            const ColoredBox(key: _preview, color: Color(0x00000000)),
            4 / 3,
            landscape: false,
            isWeb: false,
          ),
        ),
      );
      final box = tester.getRect(find.byKey(_preview));
      expect(box.height, closeTo(800, 0.01));
      expect(box.width, closeTo(600, 0.01));
      expect(box.center, const Offset(200, 400));
    },
  );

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
