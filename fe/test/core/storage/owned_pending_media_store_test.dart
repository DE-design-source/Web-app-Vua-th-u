import 'dart:typed_data';

import 'package:buildmap/core/storage/owned_pending_media_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:flutter_test/flutter_test.dart';

PendingMediaEntry _entry(String scope, String key) => PendingMediaEntry(
  scope: scope,
  key: key,
  kind: PendingMediaKind.photo,
  name: '$key.jpg',
  bytes: Uint8List.fromList([1]),
  savedAt: DateTime.now().toUtc(),
);

void main() {
  late MemoryPendingMediaStore inner;
  late String owner;
  late OwnedPendingMediaStore store;

  setUp(() {
    inner = MemoryPendingMediaStore();
    owner = pendingMediaOwnerOf(7);
    store = OwnedPendingMediaStore(inner, owner: () => owner);
  });

  test('ghi kèm người chụp; người khác đăng nhập không thấy', () async {
    await store.put(_entry('dossier-new', 'a'));
    await store.put(_entry('nt-p3', 'b'));
    expect((await inner.load('dossier-new')).single.meta['owner'], 'u7');

    owner = pendingMediaOwnerOf(8);
    expect(await store.load('dossier-new'), isEmpty);
    expect(await store.load('nt-p3'), isEmpty);
    expect(await store.counts(), isEmpty);

    owner = pendingMediaOwnerOf(7);
    expect((await store.load('dossier-new')).single.key, 'a');
    expect(await store.counts(), {'dossier-new': 1, 'nt-p3': 1});
  });

  test(
    'ảnh khách chụp: người vừa đăng nhập nhận, người sau không thấy',
    () async {
      owner = pendingMediaOwnerOf(null);
      await store.put(_entry('dossier-new', 'a'));

      owner = pendingMediaOwnerOf(7);
      expect((await store.load('dossier-new')).single.meta['owner'], 'u7');

      owner = pendingMediaOwnerOf(8);
      expect(await store.load('dossier-new'), isEmpty);
    },
  );

  test(
    'xoá hết ảnh chờ của một người ở mọi nhóm, giữ của người khác',
    () async {
      await store.put(_entry('dossier-12', 'a'));
      await store.put(_entry('nt-p3', 'b'));
      owner = pendingMediaOwnerOf(8);
      await store.put(_entry('nt-p3', 'c'));

      await store.removeOwnedBy(pendingMediaOwnerOf(7));
      expect(await inner.counts(), {'nt-p3': 1});
      expect((await inner.load('nt-p3')).single.key, 'c');
    },
  );

  test('bỏ một nhóm: chỉ xoá mục mình thấy', () async {
    await store.put(_entry('dossier-12', 'a'));
    owner = pendingMediaOwnerOf(8);
    await store.put(_entry('dossier-12', 'b'));

    await store.removeScope('dossier-12');
    expect((await inner.load('dossier-12')).single.key, 'a');
  });

  test(
    'video chờ của bản app cũ: không đếm, không đọc ra, xoá khỏi máy',
    () async {
      await store.put(_entry('dossier-12', 'a'));
      await inner.put(
        PendingMediaEntry(
          scope: 'dossier-12',
          key: 'b',
          kind: PendingMediaKind.video,
          name: 'clip.mp4',
          bytes: Uint8List.fromList([1]),
          savedAt: DateTime.now().toUtc(),
        ),
      );
      expect(await store.counts(), {'dossier-12': 1});
      expect((await store.load('dossier-12')).map((e) => e.key), ['a']);
      expect((await inner.load('dossier-12')).map((e) => e.key), ['a']);
    },
  );
}
