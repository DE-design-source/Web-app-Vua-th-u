import 'dart:io';
import 'dart:typed_data';

import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:flutter_test/flutter_test.dart';

PendingMediaEntry _entry(
  String scope,
  String key, {
  PendingMediaKind kind = PendingMediaKind.photo,
  DateTime? savedAt,
  List<int> bytes = const [1, 2, 3],
}) => PendingMediaEntry(
  scope: scope,
  key: key,
  kind: kind,
  name: '$key.jpg',
  bytes: Uint8List.fromList(bytes),
  savedAt: savedAt ?? DateTime.utc(2026, 12, 15),
  meta: {'lat': 16.05, 'addr': '12 Lê Lợi'},
);

/// Cùng một bộ kiểm tra cho kho trong bộ nhớ và kho file trên máy.
void _contract(String name, PendingMediaStore Function() make) {
  group(name, () {
    test('đọc lại đúng thứ tự key, đúng dữ liệu, theo từng nhóm', () async {
      final store = make();
      await store.put(_entry('dossier-1', '002', bytes: [2]));
      await store.put(_entry('dossier-1', '001', bytes: [1]));
      await store.put(
        _entry('dossier-10', '003', kind: PendingMediaKind.video),
      );
      final list = await store.load('dossier-1');
      expect(list.map((e) => e.key), ['001', '002']);
      expect(list.first.bytes, [1]);
      expect(list.first.name, '001.jpg');
      expect(list.first.meta, {'lat': 16.05, 'addr': '12 Lê Lợi'});
      final video = (await store.load('dossier-10')).single;
      expect(video.kind, PendingMediaKind.video);
      expect(await store.counts(), {'dossier-1': 2, 'dossier-10': 1});
    });

    test('ghi đè cùng key, xoá từng mục', () async {
      final store = make();
      await store.put(_entry('s', '001', bytes: [1]));
      await store.put(_entry('s', '001', bytes: [9]));
      expect((await store.load('s')).single.bytes, [9]);
      await store.remove('s', '001');
      expect(await store.load('s'), isEmpty);
      await store.remove('s', 'khong-co');
    });

    test('dọn mục lưu trước mốc, giữ mục mới', () async {
      final store = make();
      await store.put(_entry('s', '001', savedAt: DateTime.utc(2026, 12, 1)));
      await store.put(_entry('s', '002', savedAt: DateTime.utc(2026, 12, 14)));
      await store.removeOlderThan(DateTime.utc(2026, 12, 8));
      expect((await store.load('s')).map((e) => e.key), ['002']);
    });
  });
}

void main() {
  _contract('MemoryPendingMediaStore', MemoryPendingMediaStore.new);

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pending_media_'));
  tearDown(() => dir.deleteSync(recursive: true));
  _contract('DevicePendingMediaStore (file)', () {
    return DevicePendingMediaStore(root: dir);
  });

  test('kho bộ nhớ đầy thì báo hết chỗ, không ghi', () async {
    final store = MemoryPendingMediaStore(capacity: 4);
    await store.put(_entry('s', '001'));
    await expectLater(
      store.put(_entry('s', '002')),
      throwsA(
        isA<PendingMediaException>().having(
          (e) => e.message,
          'message',
          pendingMediaFullMessage,
        ),
      ),
    );
    expect((await store.load('s')).length, 1);
  });

  test('file: mục hỏng (thiếu ảnh) bị bỏ qua và xoá', () async {
    final store = DevicePendingMediaStore(root: dir);
    await store.put(_entry('s', '001'));
    await store.put(_entry('s', '002'));
    File('${dir.path}/s/001.bin').deleteSync();
    expect((await store.load('s')).map((e) => e.key), ['002']);
    expect(File('${dir.path}/s/001.json').existsSync(), isFalse);
  });

  test('file: thư mục không ghi được thì báo lỗi lưu tạm', () async {
    final blocker = File('${dir.path}/blocked')..writeAsStringSync('x');
    final store = DevicePendingMediaStore(root: Directory(blocker.path));
    await expectLater(
      store.put(_entry('s', '001')),
      throwsA(isA<PendingMediaException>()),
    );
  });
}
