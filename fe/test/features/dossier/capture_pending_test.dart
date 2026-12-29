import 'dart:typed_data';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

CaptureController _capture(
  PendingMediaStore store, {
  FakeDossierRepository? repository,
  int? dossierId,
}) => CaptureController(
  repository: repository ?? FakeDossierRepository(),
  location: const FakeLocationService(),
  maxPhotos: 20,
  minPhotos: 5,
  dossierId: dossierId,
  pendingStore: store,
);

const CapturePlace _site = (
  position: DevicePosition(lat: 16.05, lng: 108.2, accuracy: 8),
  address: '12 Lê Lợi',
);

void _shoot(CaptureController c, int i, {Uint8List? fingerprint}) => c.addShot(
  'camera_$i.jpg',
  Uint8List.fromList([i]),
  DateTime.utc(2026, 12, 15, 2, i),
  fingerprint: fingerprint ?? Uint8List.fromList([i, i, i, i, i, i, i, i]),
  at: _site,
);

final _pattern = Uint8List.fromList(
  List.generate(photoFingerprintLength, (k) => (k * 37) % 251),
);

void main() {
  test(
    'tải lại trang sau khi chụp: ảnh về lại đúng thứ tự, đủ thông tin',
    () async {
      final store = MemoryPendingMediaStore();
      final first = _capture(store);
      for (var i = 1; i <= 3; i++) {
        _shoot(first, i);
      }
      await first.pendingIdle;
      first.dispose(); // tab bị đóng, ảnh trong bộ nhớ mất

      final again = _capture(store);
      await again.restorePending();
      expect(again.shots.map((s) => s.name), [
        'camera_1.jpg',
        'camera_2.jpg',
        'camera_3.jpg',
      ]);
      final shot = again.shots.first;
      expect(shot.bytes, [1]);
      expect(shot.takenAt, DateTime.utc(2026, 12, 15, 2, 1));
      expect(shot.position?.lat, 16.05);
      expect(shot.position?.lng, 108.2);
      expect(shot.address, '12 Lê Lợi');
      expect(shot.fingerprint, [1, 1, 1, 1, 1, 1, 1, 1]);
      expect(shot.metaJson(), first.shots.first.metaJson());
      expect(again.takeNotice(), (
        text: 'Đã khôi phục 3 ảnh chưa tải lên.',
        failed: false,
      ));
      expect(again.takeNotice(), isNull);
    },
  );

  test('video chờ của bản app cũ: không đưa lại, không tải lên', () async {
    final store = MemoryPendingMediaStore();
    await store.put(
      PendingMediaEntry(
        scope: 'dossier-12',
        key: '00000000000000001-legacy',
        kind: PendingMediaKind.video,
        name: 'clip.mp4',
        bytes: Uint8List(4),
        savedAt: DateTime.now().toUtc(),
      ),
    );
    final repository = FakeDossierRepository();
    final only = _capture(store, repository: repository, dossierId: 12);
    await only.restorePending();
    expect(only.hasMedia, isFalse);
    expect(only.takeNotice(), isNull);
    expect(await only.upload(), isFalse);

    final mixed = _capture(store, repository: repository, dossierId: 12);
    _shoot(mixed, 1);
    await mixed.restorePending();
    expect(mixed.shots.map((s) => s.name), ['camera_1.jpg']);
    expect(await mixed.upload(), isTrue);
    expect(repository.calls, ['add 1']);
  });

  test('ảnh đã khôi phục giữ dấu ảnh và đứng trước ảnh mới', () async {
    final store = MemoryPendingMediaStore();
    final first = _capture(store);
    _shoot(first, 1, fingerprint: _pattern);
    await first.pendingIdle;
    final again = _capture(store);
    _shoot(again, 2);
    await again.restorePending();
    expect(again.shots.map((s) => s.name), ['camera_1.jpg', 'camera_2.jpg']);
    // Dấu ảnh còn nguyên: màn chụp vẫn so được ảnh chụp lặp với ảnh đã khôi phục.
    expect(again.shots.first.fingerprint, _pattern);
    await again.pendingIdle;
    expect((await store.load('dossier-new')).length, 2);
  });

  test(
    'tải lên xong thì xoá khỏi máy; hồ sơ mới có mã thì không còn ở nhóm "mới"',
    () async {
      final store = MemoryPendingMediaStore();
      final c = _capture(store);
      for (var i = 1; i <= 5; i++) {
        _shoot(c, i);
      }
      expect(await c.upload(), isTrue);
      await c.pendingIdle;
      expect(c.dossierId, 12);
      expect(await store.counts(), isEmpty);
    },
  );

  test('tải lỗi giữa chừng: ảnh chưa gửi chuyển sang hồ sơ vừa tạo', () async {
    final store = MemoryPendingMediaStore();
    final repo = _FailSecond();
    final c = _capture(store, repository: repo);
    for (var i = 1; i <= 6; i++) {
      _shoot(c, i);
    }
    expect(await c.upload(), isFalse);
    await c.pendingIdle;
    expect(await store.counts(), {'dossier-12': 2});
    final again = _capture(store, dossierId: 12);
    await again.restorePending();
    expect(again.shots.map((s) => s.name), ['camera_5.jpg', 'camera_6.jpg']);
  });

  test(
    'mất mạng lúc tạo hồ sơ rồi tải lại trang: gửi lại cùng mã yêu cầu',
    () async {
      final store = MemoryPendingMediaStore();
      final first = _capture(store);
      _shoot(first, 1);
      await first.pendingIdle;
      final again = _capture(store);
      await again.restorePending();
      expect(again.createRequestId, first.createRequestId);
    },
  );

  test(
    'bỏ một ảnh thì xoá khỏi máy; bỏ hết khi thoát thì xoá cả nhóm',
    () async {
      final store = MemoryPendingMediaStore();
      final c = _capture(store, dossierId: 7);
      _shoot(c, 1);
      _shoot(c, 2);
      c.removeAt(0);
      await c.pendingIdle;
      expect((await store.load('dossier-7')).single.name, 'camera_2.jpg');
      await c.discardPending();
      expect(await store.counts(), isEmpty);
    },
  );

  test('máy hết chỗ: báo lỗi đỏ, ảnh vẫn ở hàng chờ', () async {
    final c = _capture(MemoryPendingMediaStore(capacity: 0));
    _shoot(c, 1);
    await c.pendingIdle;
    expect(c.shots.length, 1);
    expect(c.takeNotice(), (text: pendingMediaFullMessage, failed: true));
  });
}

/// Lô đầu tạo hồ sơ 12, lô sau rớt mạng.
class _FailSecond extends FakeDossierRepository {
  @override
  Future<UploadResultModel> addPhotos(int id, List<ShotModel> shots) =>
      throw const ApiException.timeout();
}
