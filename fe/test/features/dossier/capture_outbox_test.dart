import 'dart:typed_data';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_outbox.dart';
import 'package:buildmap/features/dossier/capture_pending.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_dossier_repository.dart';

CaptureController _capture(
  PendingMediaStore store,
  FakeDossierRepository repository, {
  int? dossierId,
}) => CaptureController(
  repository: repository,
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

void _shoot(CaptureController c, int count) {
  for (var i = 1; i <= count; i++) {
    c.addShot(
      'camera_$i.jpg',
      Uint8List.fromList([i]),
      DateTime.utc(2026, 12, 25, 2, i),
      fingerprint: Uint8List.fromList([i, i, i, i, i, i, i, i]),
      at: _site,
    );
  }
}

/// Chụp [photos] ảnh, bấm Xong lúc mất mạng rồi giữ vào hàng chờ tự gửi.
Future<void> _queueOffline(
  PendingMediaStore store,
  FakeDossierRepository repository, {
  int photos = 5,
  int? dossierId,
}) async {
  final c = _capture(store, repository, dossierId: dossierId);
  _shoot(c, photos);
  repository.nextError = const ApiException.network();
  expect(await c.upload(), isFalse);
  expect(c.offline, isTrue);
  expect(await c.keepForLater(), isTrue);
  c.dispose();
}

CaptureOutbox _outbox(
  PendingMediaStore store,
  FakeDossierRepository repository, {
  void Function()? onSent,
}) => CaptureOutbox(
  store: store,
  repository: repository,
  location: const FakeLocationService(),
  onSent: onSent,
);

void main() {
  test('mất mạng lúc gửi: ảnh chuyển sang hàng chờ tự gửi', () async {
    final store = MemoryPendingMediaStore();
    await _queueOffline(store, FakeDossierRepository());
    final scopes = (await store.counts()).keys.toList();
    expect(scopes, hasLength(1));
    expect(parseOutboxScope(scopes.single)?.dossierId, isNull);
    expect(await store.load('dossier-new'), isEmpty);

    final outbox = _outbox(store, FakeDossierRepository());
    await outbox.refresh();
    expect(outbox.items.single.mediaLabel, '5 ảnh');
    expect(outbox.items.single.cover, Uint8List.fromList([1]));
  });

  test(
    'máy chủ từ chối (không phải mất mạng) thì không giữ vào hàng chờ',
    () async {
      final store = MemoryPendingMediaStore();
      final repository = FakeDossierRepository();
      final c = _capture(store, repository);
      _shoot(c, 5);
      repository.nextError = const ApiException('Lỗi', status: 500);
      expect(await c.upload(), isFalse);
      expect(c.offline, isFalse);
    },
  );

  test(
    'có mạng lại: gửi đúng lô cũ (cùng mã), xong thì xoá khỏi máy',
    () async {
      final store = MemoryPendingMediaStore();
      await _queueOffline(store, FakeDossierRepository());
      final scope = (await store.counts()).keys.single;
      var sent = 0;
      final repository = FakeDossierRepository();
      final outbox = _outbox(store, repository, onSent: () => sent++);
      await outbox.send();
      expect(repository.calls, ['create 4', 'add 1']);
      expect(repository.createIds.single, parseOutboxScope(scope)?.id);
      expect(outbox.items, isEmpty);
      expect(await store.counts(), isEmpty);
      expect(sent, 1);
    },
  );

  test(
    'video chờ của bản app cũ trong hàng chờ tự gửi: bỏ, chỉ gửi ảnh',
    () async {
      final store = MemoryPendingMediaStore();
      await _queueOffline(
        store,
        FakeDossierRepository(),
        photos: 2,
        dossierId: 7,
      );
      final scope = (await store.counts()).keys.single;
      await store.put(
        PendingMediaEntry(
          scope: scope,
          key: '00000000000000001-legacy',
          kind: PendingMediaKind.video,
          name: 'clip.mp4',
          bytes: Uint8List(4),
          savedAt: DateTime.now().toUtc(),
        ),
      );
      final repository = FakeDossierRepository();
      final outbox = _outbox(store, repository);
      await outbox.refresh();
      expect(outbox.items.single.mediaLabel, '2 ảnh');
      await outbox.send();
      expect(repository.calls, ['add 2']);
      expect(await store.counts(), isEmpty);
    },
  );

  test('vẫn mất mạng: giữ nguyên trên máy để lần sau gửi tiếp', () async {
    final store = MemoryPendingMediaStore();
    await _queueOffline(store, FakeDossierRepository());
    final repository = FakeDossierRepository()
      ..nextError = const ApiException.timeout();
    var sent = 0;
    final outbox = _outbox(store, repository, onSent: () => sent++);
    await outbox.send();
    expect(outbox.items.single.photos, 5);
    expect(sent, 0);

    await outbox.send();
    expect(outbox.items, isEmpty);
    expect(sent, 1);
  });

  test(
    'chụp thêm cho hồ sơ có sẵn lúc mất mạng: tự gửi vào đúng hồ sơ',
    () async {
      final store = MemoryPendingMediaStore();
      await _queueOffline(
        store,
        FakeDossierRepository(),
        photos: 2,
        dossierId: 7,
      );
      final outbox = _outbox(store, FakeDossierRepository());
      await outbox.refresh();
      expect(outbox.items.single.dossierId, 7);

      final repository = FakeDossierRepository();
      await _outbox(store, repository).send();
      expect(repository.calls, ['add 2']);
      expect(await store.counts(), isEmpty);
    },
  );

  test('máy không giữ được ảnh (hết chỗ): không vào hàng chờ', () async {
    final store = MemoryPendingMediaStore(capacity: 2);
    final repository = FakeDossierRepository();
    final c = _capture(store, repository);
    _shoot(c, 5);
    await c.pendingIdle;
    repository.nextError = const ApiException.network();
    await c.upload();
    expect(await c.keepForLater(), isFalse);
  });
}
