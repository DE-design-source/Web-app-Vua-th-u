import 'package:buildmap/core/device/capture_camera.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_viewfinder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _problem = 'Không mở được máy ảnh (NotReadableError).';

Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback onBack,
  VoidCallback? onRetry,
  VoidCallback? onSettings,
  String problem = _problem,
  bool canOpenSettings = true,
}) async {
  final camera = CaptureCamera(onVideo: (_) {}, onError: (_) {})
    ..error = problem;
  addTearDown(camera.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: NtCaptureViewfinder(
          camera: camera,
          onBack: onBack,
          onRetry: onRetry,
          onSettings: onSettings,
          canOpenSettings: canOpenSettings,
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
    var back = 0;
    await _pump(tester, onBack: () => back++, onRetry: () => retried++);
    expect(find.text('Chưa dùng được máy ảnh'), findsOneWidget);
    expect(find.text(_problem), findsOneWidget);
    expect(find.text('Quay lại'), findsNothing);
    await tester.tap(find.text('Mở máy ảnh'));
    expect(retried, 1);
    expect(back, 0);
  });

  testWidgets('lỗi máy ảnh không có onRetry: mời quay lại', (tester) async {
    var back = 0;
    await _pump(tester, onBack: () => back++);
    expect(find.text('Mở máy ảnh'), findsNothing);
    await tester.tap(find.text('Quay lại'));
    expect(back, 1);
  });

  const denied = 'Không mở được máy ảnh. Kiểm tra quyền máy ảnh trong Cài đặt.';

  testWidgets('bị từ chối quyền máy ảnh: nút Mở Cài đặt', (tester) async {
    var opened = 0;
    await _pump(
      tester,
      onBack: () {},
      onSettings: () => opened++,
      problem: denied,
    );
    expect(find.text('Quay lại'), findsNothing);
    await tester.tap(find.text('Mở Cài đặt'));
    expect(opened, 1);
  });

  testWidgets(
    'web không mở được Cài đặt, lỗi khác quyền: không có nút Cài đặt',
    (tester) async {
      await _pump(
        tester,
        onBack: () {},
        onSettings: () {},
        problem: denied,
        canOpenSettings: false,
      );
      expect(find.text('Mở Cài đặt'), findsNothing);
      await _pump(tester, onBack: () {}, onSettings: () {});
      expect(find.text('Mở Cài đặt'), findsNothing);
      expect(find.text('Quay lại'), findsOneWidget);
    },
  );
}
