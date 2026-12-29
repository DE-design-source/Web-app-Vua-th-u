import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/app/pending_media_hint.dart';
import 'package:buildmap/core/storage/owned_pending_media_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

PendingMediaEntry _entry(String scope, String key) => PendingMediaEntry(
  scope: scope,
  key: key,
  kind: PendingMediaKind.photo,
  name: '$key.jpg',
  bytes: Uint8List.fromList([1]),
  savedAt: DateTime.now().toUtc(),
);

Future<OwnedPendingMediaStore> _open(WidgetTester tester) async {
  final store = OwnedPendingMediaStore(
    MemoryPendingMediaStore(),
    owner: () => pendingMediaOwnerOf(7),
  );
  await store.put(_entry('dossier-12', 'a'));
  await store.put(_entry('dossier-12', 'b'));
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => AppButton(
          label: 'mở',
          onPressed: () => unawaited(remindPendingMedia(context, store)),
        ),
      ),
    ),
  );
  await tester.tap(find.text('mở'));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('nhắc ghi mã hồ sơ HS-xxxxx, không bảo bấm nút đã ẩn', (
    tester,
  ) async {
    await _open(tester);
    expect(find.textContaining('HS-00012'), findsWidgets);
    expect(find.textContaining('2 ảnh chưa tải lên'), findsOneWidget);
    expect(find.textContaining('Chụp thêm bằng camera'), findsNothing);
    expect(find.text('Bỏ'), findsOneWidget);
  });

  testWidgets('bấm "Bỏ": xoá ảnh treo của hồ sơ đó, lần sau không nhắc', (
    tester,
  ) async {
    final store = await _open(tester);
    await tester.tap(find.text('Bỏ'));
    await tester.pumpAndSettle();
    expect(await store.counts(), isEmpty);
    expect(find.text('Đã bỏ ảnh chưa tải lên của HS-00012.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('bấm "Hủy": giữ ảnh để tải tiếp', (tester) async {
    final store = await _open(tester);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(await store.counts(), {'dossier-12': 2});
  });
}
