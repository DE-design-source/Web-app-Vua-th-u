import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_outbox.dart';
import 'package:buildmap/features/dossier/pages/capture_page.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:buildmap/features/dossier/widgets/outbox_card.dart';
import 'package:buildmap/shared/ui/app_notice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fakes.dart';
import '../fake_dossier_repository.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Mở màn chụp có 2 ảnh, mạng hỏng ở lần gửi đầu; trả về số lần gọi [CapturePage.onQueued].
Future<List<int>> _open(
  WidgetTester tester,
  MemoryPendingMediaStore store,
  ApiException error, {
  bool canQueue = true,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repository = FakeDossierRepository()..nextError = error;
  final controller = CaptureController(
    repository: repository,
    location: const FakeLocationService(),
    maxPhotos: 20,
    minPhotos: 5,
    maxVideos: 5,
    pendingStore: store,
  );
  final queued = <int>[];
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      theme: AppTheme.light,
      builder: (context, child) =>
          AppNoticeHost(child: child ?? const SizedBox.shrink()),
      home: const Text('Trang Hồ sơ'),
    ),
  );
  unawaited(
    navigator.currentState?.push(
      MaterialPageRoute<Object?>(
        builder: (_) => CapturePage(
          controller: controller,
          listCameras: () async => [],
          onQueued: canQueue ? () => queued.add(1) : null,
        ),
      ),
    ),
  );
  await _frames(tester);
  controller.addPicked([
    for (var i = 0; i < 2; i++)
      ShotModel(name: 'a$i.jpg', bytes: Uint8List.fromList([i])),
  ]);
  await _frames(tester);
  await tester.tap(find.textContaining('Xong ·'));
  await _frames(tester);
  return queued;
}

void main() {
  testWidgets('bấm Xong lúc mất mạng: báo đã lưu, đóng màn chụp, chờ tự gửi', (
    tester,
  ) async {
    final store = MemoryPendingMediaStore();
    final queued = await _open(tester, store, const ApiException.network());
    expect(find.text('Đã lưu trên máy, có mạng sẽ tự gửi.'), findsOneWidget);
    expect(find.byType(CapturePage), findsNothing);
    expect(find.text('Trang Hồ sơ'), findsOneWidget);
    expect(queued, [1]);
    expect((await store.counts()).keys.single, startsWith('outbox-new-'));
  });

  testWidgets('máy chủ báo lỗi (không phải mất mạng): giữ màn chụp, báo lỗi', (
    tester,
  ) async {
    final store = MemoryPendingMediaStore();
    final queued = await _open(
      tester,
      store,
      const ApiException('Máy chủ đang lỗi.', status: 500),
    );
    expect(find.byType(CapturePage), findsOneWidget);
    expect(find.text('Máy chủ đang lỗi.'), findsOneWidget);
    expect(queued, isEmpty);
  });

  testWidgets('trang Hồ sơ: hồ sơ còn trên máy hiện nhãn Chờ gửi', (
    tester,
  ) async {
    final store = MemoryPendingMediaStore();
    await _open(tester, store, const ApiException.network());
    final outbox = CaptureOutbox(
      store: store,
      repository: FakeDossierRepository(),
      location: const FakeLocationService(),
    );
    addTearDown(outbox.dispose);
    await tester.runAsync(outbox.refresh);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: OutboxCard(item: outbox.items.single)),
      ),
    );
    expect(find.text('Chờ gửi'), findsOneWidget);
    expect(find.text('2 ảnh'), findsOneWidget);
  });
}
