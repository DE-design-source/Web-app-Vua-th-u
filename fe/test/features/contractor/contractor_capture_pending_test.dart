import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_capture_pending.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';
import 'fake_gallery_saver.dart';

ContractorCaptureController _controller(
  PendingMediaStore store,
  FakeContractorRepository repo, {
  int? projectId,
}) => ContractorCaptureController(
  repository: repo,
  location: const FakeLocationService(),
  settings: FakeContractorSettingsStore(),
  gallery: FakeGallerySaver(),
  projectId: projectId,
  pendingStore: store,
);

final _at = DateTime.utc(2026, 12, 15, 2, 30);

void main() {
  test('nhóm lưu theo chỗ mở màn chụp', () {
    expect(ntPendingScope(5, 9), 'nt-p5');
    expect(ntPendingScope(null, 9), 'nt-s9');
    expect(ntPendingScope(null, null), 'nt-new');
  });

  test(
    'app bị đóng sau khi chụp: mở lại dự án đó thì ảnh, video về lại',
    () async {
      final store = MemoryPendingMediaStore();
      final repo = FakeContractorRepository();
      final first = _controller(store, repo, projectId: 5);
      first
        ..addShot(
          'a.jpg',
          Uint8List.fromList([1]),
          _at,
          place: (
            position: const DevicePosition(lat: 16.05, lng: 108.2, accuracy: 5),
            address: '12 Lê Lợi',
          ),
        )
        ..addShot('b.jpg', Uint8List.fromList([2]), _at)
        ..addVideo(UploadFile(name: 'v.mp4', bytes: Uint8List(3)));
      await first.pendingIdle;
      first.dispose();

      final other = _controller(store, repo, projectId: 6);
      await other.restorePending();
      expect(other.hasMedia, isFalse);

      final again = _controller(store, repo, projectId: 5);
      await again.restorePending();
      expect(again.shots.map((s) => s.name), ['a.jpg', 'b.jpg']);
      final a = again.shots.first;
      expect(
        (a.takenAt, a.lat, a.lng, a.address),
        (_at, 16.05, 108.2, '12 Lê Lợi'),
      );
      expect(again.videos.single.name, 'v.mp4');
      expect(
        again.takeNotice()?.text,
        'Đã khôi phục 2 ảnh và 1 video chưa tải lên.',
      );
    },
  );

  test('tải nhật ký xong thì xoá khỏi máy', () async {
    final store = MemoryPendingMediaStore();
    final c = _controller(store, FakeContractorRepository(), projectId: 5)
      ..addShot('a.jpg', Uint8List.fromList([1]), _at)
      ..addVideo(UploadFile(name: 'v.mp4', bytes: Uint8List(3)));
    await c.pendingIdle;
    expect(await store.counts(), {'nt-p5': 2});
    expect(await c.upload(''), isNotNull);
    await c.pendingIdle;
    expect(await store.counts(), isEmpty);
  });

  test('bỏ ảnh, bỏ hết khi thoát: xoá khỏi máy', () async {
    final store = MemoryPendingMediaStore();
    final c = _controller(store, FakeContractorRepository())
      ..addShot('a.jpg', Uint8List.fromList([1]), _at)
      ..addShot('b.jpg', Uint8List.fromList([2]), _at)
      ..removeAt(0);
    await c.pendingIdle;
    expect((await store.load('nt-new')).single.name, 'b.jpg');
    await c.discardPending();
    expect(await store.counts(), isEmpty);
  });
}
