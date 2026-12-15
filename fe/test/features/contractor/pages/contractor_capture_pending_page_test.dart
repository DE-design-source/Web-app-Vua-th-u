import 'dart:typed_data';

import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/pages/contractor_capture_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_contractor_repository.dart';
import '../fake_contractor_settings_store.dart';
import '../fake_gallery_saver.dart';

/// Máy test không có máy ảnh, đồng hồ khung ngắm chạy mãi: chạy đủ khung hình rồi dừng.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ContractorCaptureController> _open(
  WidgetTester tester,
  PendingMediaStore store,
) async {
  tester.view.physicalSize = const Size(360, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeContractorRepository();
  final controller = ContractorCaptureController(
    repository: repo,
    location: const FakeLocationService(),
    settings: FakeContractorSettingsStore(),
    gallery: FakeGallerySaver(),
    projectId: 5,
    pendingStore: store,
    brandWait: Duration.zero,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: ContractorCapturePage(
        repo: repo,
        location: const FakeLocationService(),
        projectId: 5,
        controller: controller,
      ),
    ),
  );
  await _settle(tester);
  return controller;
}

final _at = DateTime.utc(2026, 12, 15, 2, 30);

void main() {
  testWidgets(
    'nhật ký: rời app rồi quay lại, ảnh vẫn còn và vẫn giữ trên máy',
    (tester) async {
      final store = MemoryPendingMediaStore();
      final c = await _open(tester, store);
      c
        ..addShot('a.jpg', Uint8List.fromList([1]), _at)
        ..addShot('b.jpg', Uint8List.fromList([2]), _at);
      await _settle(tester);
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await _settle(tester);
      }
      expect(c.shots.map((s) => s.name), ['a.jpg', 'b.jpg']);
      expect(await tester.runAsync(store.counts), {'nt-p5': 2});
    },
  );

  testWidgets(
    'nhật ký: app bị đóng, mở lại dự án thì ảnh hiện lại kèm câu báo',
    (tester) async {
      final store = MemoryPendingMediaStore();
      final before = ContractorCaptureController(
        repository: FakeContractorRepository(),
        location: const FakeLocationService(),
        settings: FakeContractorSettingsStore(),
        gallery: FakeGallerySaver(),
        projectId: 5,
        pendingStore: store,
      )..addShot('a.jpg', Uint8List.fromList([1]), _at);
      await tester.runAsync(() => before.pendingIdle);
      before.dispose();
      final c = await _open(tester, store);
      expect(find.text('Đã khôi phục 1 ảnh chưa tải lên.'), findsOneWidget);
      expect(c.shots.single.name, 'a.jpg');
    },
  );
}
