import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/widgets/capture_viewfinder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _problem = 'Không mở được máy ảnh (CameraAccessDenied).';

Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback onPick,
  VoidCallback? onRetry,
}) async {
  final camera = CaptureCamera(onVideo: (_) {}, onError: (_) {})
    ..error = _problem;
  addTearDown(camera.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: CaptureViewfinder(
          camera: camera,
          onPick: onPick,
          onRetry: onRetry,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('lỗi máy ảnh có onRetry: hiện "Mở máy ảnh" và bấm thì mở lại', (
    tester,
  ) async {
    var retried = 0;
    var picked = 0;
    await _pump(tester, onPick: () => picked++, onRetry: () => retried++);
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(find.text(_problem), findsOneWidget);
    expect(find.text('Chọn ảnh từ máy'), findsNothing);
    await tester.tap(find.text('Mở máy ảnh'));
    expect(retried, 1);
    expect(picked, 0);
  });

  testWidgets('lỗi máy ảnh không có onRetry: mời chọn ảnh từ máy', (
    tester,
  ) async {
    var picked = 0;
    await _pump(tester, onPick: () => picked++);
    expect(find.text('Mở máy ảnh'), findsNothing);
    await tester.tap(find.text('Chọn ảnh từ máy'));
    expect(picked, 1);
  });
}
