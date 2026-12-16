import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

/// Vị trí giả đếm số lần mở Cài đặt.
class _SettingsLocation extends FakeLocationService {
  int opened = 0;

  @override
  Future<void> openSettings() async => opened++;
}

/// Máy ảnh (kênh nền tảng của gói camera) trả lỗi [code] khi mở.
Future<_SettingsLocation> _open(WidgetTester tester, String code) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  const channel = MethodChannel('plugins.flutter.io/camera');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    channel,
    (call) async => throw PlatformException(code: code),
  );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  final location = _SettingsLocation();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: ContractorCapturePage(
        repo: FakeContractorRepository(),
        location: location,
        settings: FakeContractorSettingsStore(),
        gallery: FakeGallerySaver(),
        isWeb: false,
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  return location;
}

void main() {
  testWidgets('máy ảnh đang bận (app thật): có nút Mở máy ảnh để thử lại', (
    tester,
  ) async {
    await _open(tester, 'CameraAccessBusy');
    expect(find.textContaining('Bấm Mở máy ảnh để thử lại'), findsOneWidget);
    expect(find.text('Mở máy ảnh'), findsOneWidget);
    expect(find.text('Quay lại'), findsNothing);
  });

  testWidgets('bị từ chối quyền máy ảnh: có nút Mở Cài đặt', (tester) async {
    final location = await _open(tester, 'CameraAccessDenied');
    expect(find.text('Mở máy ảnh'), findsNothing);
    await tester.tap(find.text('Mở Cài đặt'));
    await tester.pump();
    expect(location.opened, 1);
  });
}
