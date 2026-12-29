import 'dart:typed_data';

import 'package:buildmap/core/storage/pending_media_keeper.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _Item {
  _Item(this.name, [List<int> bytes = const [1]])
    : bytes = Uint8List.fromList(bytes);

  final String name;
  final Uint8List bytes;
}

PendingMediaData _encode(_Item i) =>
    (name: i.name, bytes: i.bytes, meta: {'n': i.name});

void main() {
  late MemoryPendingMediaStore store;
  late List<String> problems;
  late PendingMediaKeeper keeper;

  setUp(() {
    store = MemoryPendingMediaStore();
    problems = [];
    keeper = PendingMediaKeeper(store, 'dossier-new', onProblem: problems.add);
  });

  Future<List<String>> names(String scope) async => [
    for (final e in await store.load(scope)) e.name,
  ];

  test('mục mới được ghi theo thứ tự, mục bị bỏ thì xoá', () async {
    final a = _Item('a'), b = _Item('b'), c = _Item('c');
    keeper.sync(PendingMediaKind.photo, [a, b], _encode);
    keeper.sync(PendingMediaKind.photo, [a, b, c], _encode);
    await keeper.idle;
    expect(await names('dossier-new'), ['a', 'b', 'c']);
    keeper.sync(PendingMediaKind.photo, [a, c], _encode);
    await keeper.idle;
    expect(await names('dossier-new'), ['a', 'c']);
  });

  test('thay một mục cùng chỗ (điền địa chỉ) thì ghi đè, giữ thứ tự', () async {
    final a = _Item('a'), b = _Item('b');
    keeper.sync(PendingMediaKind.photo, [a, b], _encode);
    keeper.sync(PendingMediaKind.photo, [_Item('a2'), b], _encode);
    await keeper.idle;
    expect(await names('dossier-new'), ['a2', 'b']);
  });

  test('video chờ của bản app cũ: không khôi phục, xoá khỏi máy', () async {
    await store.put(
      PendingMediaEntry(
        scope: 'dossier-new',
        key: '00000000000000001',
        kind: PendingMediaKind.video,
        name: 'clip.mp4',
        bytes: Uint8List(1),
        savedAt: DateTime.now().toUtc(),
      ),
    );
    keeper.sync(PendingMediaKind.photo, [_Item('p')], _encode);
    await keeper.idle;
    final restored = await keeper.restore();
    expect(restored, isEmpty);
    expect(await names('dossier-new'), ['p']);
  });

  test('hồ sơ vừa có mã: chuyển cả nhóm sang mã đó', () async {
    final a = _Item('a'), b = _Item('b');
    keeper.sync(PendingMediaKind.photo, [a, b], _encode);
    keeper.moveTo('dossier-12');
    keeper.sync(PendingMediaKind.photo, [b], _encode);
    await keeper.idle;
    expect(await names('dossier-new'), isEmpty);
    expect(await names('dossier-12'), ['b']);
    expect(keeper.scope, 'dossier-12');
  });

  test('khôi phục: bỏ mục quá 7 ngày, không lấy lại mục đang giữ', () async {
    await store.put(
      PendingMediaEntry(
        scope: 'dossier-new',
        key: '00000000000000001',
        kind: PendingMediaKind.photo,
        name: 'cu',
        bytes: Uint8List(1),
        savedAt: DateTime.now().toUtc().subtract(const Duration(days: 8)),
      ),
    );
    await store.put(
      PendingMediaEntry(
        scope: 'dossier-new',
        key: '00000000000000002',
        kind: PendingMediaKind.photo,
        name: 'moi',
        bytes: Uint8List(1),
        savedAt: DateTime.now().toUtc(),
      ),
    );
    keeper.sync(PendingMediaKind.photo, [_Item('dang-giu')], _encode);
    final restored = await keeper.restore();
    expect(restored.map((e) => e.name), ['moi']);
    expect(await names('dossier-new'), ['moi', 'dang-giu']);
  });

  test('mục đã khôi phục (adopt) không bị ghi lại, bỏ thì xoá', () async {
    final a = _Item('a');
    keeper.sync(PendingMediaKind.photo, [a], _encode);
    await keeper.idle;
    final again = PendingMediaKeeper(store, 'dossier-new', onProblem: (_) {});
    final entry = (await again.restore()).single;
    final restored = _Item('a');
    again
      ..adopt(restored, entry)
      ..sync(PendingMediaKind.photo, [restored], _encode)
      ..sync(PendingMediaKind.photo, const <_Item>[], _encode);
    await again.idle;
    expect(await store.load('dossier-new'), isEmpty);
  });

  test('bỏ hết: xoá cả nhóm, không ghi thêm', () async {
    keeper.sync(PendingMediaKind.photo, [_Item('a')], _encode);
    await keeper.discard();
    keeper.sync(PendingMediaKind.photo, [_Item('b')], _encode);
    await keeper.idle;
    expect(await store.load('dossier-new'), isEmpty);
  });

  test('ảnh quá lớn để giữ: báo rõ, không ghi', () async {
    store = MemoryPendingMediaStore(maxBytes: 2);
    keeper = PendingMediaKeeper(store, 's', onProblem: problems.add);
    keeper.sync(PendingMediaKind.photo, [
      _Item('v', [1, 2, 3]),
    ], _encode);
    await keeper.idle;
    expect(await store.load('s'), isEmpty);
    expect(problems.single, startsWith('Ảnh 1 MB quá lớn để giữ lại'));
  });

  test('máy hết chỗ: báo lỗi, không làm hỏng hàng chờ', () async {
    store = MemoryPendingMediaStore(capacity: 1);
    keeper = PendingMediaKeeper(store, 's', onProblem: problems.add);
    keeper.sync(PendingMediaKind.photo, [
      _Item('a', [1, 2]),
    ], _encode);
    await keeper.idle;
    expect(problems, [pendingMediaFullMessage]);
  });
}
