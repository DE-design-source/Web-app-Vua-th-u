import 'dart:typed_data';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

PendingMediaEntry _entry(String scope, String key) => PendingMediaEntry(
  scope: scope,
  key: key,
  kind: PendingMediaKind.photo,
  name: '$key.jpg',
  bytes: Uint8List.fromList([1]),
  savedAt: DateTime.now().toUtc(),
);

/// CTV 7 đã đăng nhập, còn ảnh chờ ở hồ sơ mới, hồ sơ 12 và (nếu là nhà thầu) dự án 3.
Future<(AppDeps, MemoryPendingMediaStore)> _signedInWithPending() async {
  final disk = MemoryPendingMediaStore();
  final deps = AppDeps(
    api: signedInServer().client(),
    store: FakeSessionStore(token: 'tok'),
    location: const FakeLocationService(),
    pendingMedia: disk,
  );
  await deps.session.start();
  for (final scope in ['dossier-new', 'dossier-12', 'nt-p3']) {
    await deps.pendingMedia.put(_entry(scope, 'k-$scope'));
  }
  return (deps, disk);
}

void main() {
  test('tự đăng xuất: xoá ảnh chờ của người đó ở mọi nhóm', () async {
    final (deps, disk) = await _signedInWithPending();
    await deps.session.signOut();
    expect(await disk.counts(), isEmpty);
  });

  test('xoá tài khoản: xoá ảnh chờ của người đó', () async {
    final (deps, disk) = await _signedInWithPending();
    await deps.session.signOut(notice: 'Đã xoá tài khoản.', forget: true);
    expect(await disk.counts(), isEmpty);
  });

  test('hết phiên: giữ ảnh chờ để đăng nhập lại gửi tiếp', () async {
    final (deps, disk) = await _signedInWithPending();
    await deps.session.signOut(expired: true);
    expect(await disk.counts(), {
      'dossier-new': 1,
      'dossier-12': 1,
      'nt-p3': 1,
    });
  });

  test('đăng xuất không xoá ảnh chờ của người khác trên cùng máy', () async {
    final (deps, disk) = await _signedInWithPending();
    await disk.put(_entry('nt-p9', 'x').copyWith(meta: {'owner': 'u9'}));
    await deps.session.signOut();
    expect(await disk.counts(), {'nt-p9': 1});
  });
}
