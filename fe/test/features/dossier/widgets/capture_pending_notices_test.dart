import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/dossier/widgets/capture_pending_notices.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

CaptureController _capture(PendingMediaStore store) => CaptureController(
  repository: FakeDossierRepository(),
  location: const FakeLocationService(),
  maxPhotos: 20,
  minPhotos: 5,
  maxVideos: 5,
  dossierId: 12,
  pendingStore: store,
);

/// Máy test không có máy ảnh, đồng hồ khung ngắm chạy mãi: chạy đủ khung hình rồi dừng.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Mở màn chụp như [CaptureRoute]: khung khôi phục bọc ngoài trang chụp.
Future<CaptureController> _open(
  WidgetTester tester,
  PendingMediaStore store,
  List<Object?> results,
) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = _capture(store);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.light,
      home: const SizedBox.shrink(),
    ),
  );
  final route = navigator.currentState?.push(
    MaterialPageRoute<Object?>(
      builder: (_) => CapturePendingNotices(
        controller: controller,
        child: CapturePage(controller: controller),
      ),
    ),
  );
  unawaited(route?.then(results.add));
  await _settle(tester);
  return controller;
}

void main() {
  testWidgets(
    'chụp xong, tab bị tải lại: mở lại màn chụp thì ảnh hiện lại kèm câu báo',
    (tester) async {
      final store = MemoryPendingMediaStore();
      final before = _capture(store)
        ..addPicked([
          for (var i = 0; i < 3; i++)
            ShotModel(name: '$i.jpg', bytes: Uint8List.fromList([i])),
        ]);
      await tester.runAsync(() => before.pendingIdle);
      before.dispose();

      final controller = await _open(tester, store, []);
      expect(find.text('Đã khôi phục 3 ảnh chưa tải lên.'), findsOneWidget);
      expect(find.textContaining('3/5 ảnh'), findsOneWidget);
      expect(controller.shots.map((s) => s.name), ['0.jpg', '1.jpg', '2.jpg']);
    },
  );

  testWidgets(
    'rời app (Zalo, về màn hình chính) rồi quay lại: ảnh vẫn còn, vẫn giữ trên máy',
    (tester) async {
      final store = MemoryPendingMediaStore();
      final results = <Object?>[];
      final controller = await _open(tester, store, results);
      controller.addPicked([
        for (var i = 0; i < 2; i++)
          ShotModel(name: '$i.jpg', bytes: Uint8List.fromList([i])),
      ]);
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
      expect(results, isEmpty);
      expect(controller.shots.map((s) => s.name), ['0.jpg', '1.jpg']);
      expect(find.textContaining('2/5 ảnh'), findsOneWidget);
      expect(await tester.runAsync(store.counts), {'dossier-12': 2});
    },
  );

  testWidgets('chọn "Bỏ và thoát" thì xoá ảnh giữ trên máy', (tester) async {
    final store = MemoryPendingMediaStore();
    final results = <Object?>[];
    final controller = await _open(tester, store, results);
    controller.addPicked([ShotModel(name: 'a.jpg', bytes: Uint8List(1))]);
    await _settle(tester);
    expect(await tester.runAsync(store.counts), {'dossier-12': 1});
    await tester.tap(find.byTooltip('Đóng'));
    await _settle(tester);
    await tester.tap(find.text('Bỏ và thoát'));
    await _settle(tester);
    expect(results, [12]);
    expect(await tester.runAsync(store.counts), isEmpty);
  });
}
