import 'dart:typed_data';

import 'package:buildmap/core/storage/owned_pending_media_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

CaptureController _capture(PendingMediaStore store) => CaptureController(
  repository: FakeDossierRepository(),
  location: const FakeLocationService(),
  maxPhotos: 20,
  minPhotos: 5,
  maxVideos: 5,
  pendingStore: store,
);

Future<void> _leaveShots(PendingMediaStore store, int count) async {
  final first = _capture(store);
  for (var i = 0; i < count; i++) {
    first.addShot('a$i.jpg', Uint8List.fromList([i]), DateTime.utc(2026, 12));
  }
  await first.pendingIdle;
  first.dispose();
}

void main() {
  test(
    'máy dùng chung: ảnh chưa gửi của CTV A không về màn chụp của B',
    () async {
      var owner = pendingMediaOwnerOf(7);
      final store = OwnedPendingMediaStore(
        MemoryPendingMediaStore(),
        owner: () => owner,
      );
      await _leaveShots(store, 6);

      owner = pendingMediaOwnerOf(8);
      final b = _capture(store);
      await b.restorePending();
      expect(b.shots, isEmpty);
      expect(b.takeNotice(), isNull);

      owner = pendingMediaOwnerOf(7);
      final a = _capture(store);
      await a.restorePending();
      expect(a.shots, hasLength(6));
      expect(a.takeNotice()?.text, 'Đã khôi phục 6 ảnh chưa tải lên.');
    },
  );

  test('khách chụp rồi đăng nhập: người vừa đăng nhập được nhận ảnh', () async {
    var owner = pendingMediaOwnerOf(null);
    final store = OwnedPendingMediaStore(
      MemoryPendingMediaStore(),
      owner: () => owner,
    );
    await _leaveShots(store, 2);

    owner = pendingMediaOwnerOf(7);
    final c = _capture(store);
    await c.restorePending();
    expect(c.shots, hasLength(2));
  });
}
