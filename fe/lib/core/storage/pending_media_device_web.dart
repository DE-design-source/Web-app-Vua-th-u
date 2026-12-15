import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:buildmap/core/storage/pending_media_idb.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';

/// Web: IndexedDB (localStorage chỉ vài MB, không đủ cho ảnh). Mỗi mục là một bản ghi
/// `{id: "<scope>/<key>", scope, key, kind, name, saved_at, meta, bytes}`.
class DevicePendingMediaStore implements PendingMediaStore {
  const DevicePendingMediaStore();

  /// Video lớn hơn thì không giữ: Safari trên iPhone dễ hết hạn mức của trang.
  static const int webMaxBytes = 50 * 1024 * 1024;

  @override
  int get maxBytes => webMaxBytes;

  static Future<IdbDatabase>? _db;

  static Future<IdbDatabase> _open() => _db ??= openPendingMediaDb().then(
    (db) => db,
    onError: (Object e) {
      _db = null;
      throw _problem(e);
    },
  );

  static PendingMediaException _problem(Object error) => PendingMediaException(
    error is IdbFailure && error.quota
        ? pendingMediaFullMessage
        : 'Trình duyệt không cho lưu tạm ảnh, video (có thể đang ở chế độ ẩn danh). '
              'Hãy tải lên ngay, đừng tải lại trang.',
  );

  Future<T> _run<T>(
    String mode,
    Future<T> Function(IdbObjectStore store) body,
  ) async {
    final db = await _open();
    try {
      final tx = db.transaction(pendingMediaStoreName.toJS, mode);
      final done = idbDone(tx);
      final result = await body(tx.objectStore(pendingMediaStoreName));
      await done;
      return result;
    } on Object catch (e) {
      throw _problem(e);
    }
  }

  static IdbKeyRange _range(String scope) =>
      IdbKeyRange.bound('$scope/', '${scope}0'); // '0' đứng ngay sau '/'

  @override
  Future<List<PendingMediaEntry>> load(String scope) =>
      _run('readonly', (store) async {
        final rows = await idbRequest(store.getAll(_range(scope)));
        if (rows == null || !rows.isA<JSArray>()) return <PendingMediaEntry>[];
        final list = (rows as JSArray<IdbRecord>).toDart;
        return [for (final r in list) ?_entry(r)]
          ..sort((a, b) => a.key.compareTo(b.key));
      });

  static PendingMediaEntry? _entry(IdbRecord r) {
    final meta = jsonDecode(r.meta);
    return PendingMediaEntry(
      scope: r.scope,
      key: r.key,
      kind: r.kind == 'video' ? PendingMediaKind.video : PendingMediaKind.photo,
      name: r.name,
      bytes: r.bytes.toDart,
      savedAt: DateTime.fromMillisecondsSinceEpoch(
        r.savedAt.toInt(),
        isUtc: true,
      ),
      meta: meta is Map<String, dynamic> ? meta : const {},
    );
  }

  @override
  Future<void> put(PendingMediaEntry e) => _run('readwrite', (store) async {
    final record = IdbRecord(
      id: '${e.scope}/${e.key}',
      scope: e.scope,
      key: e.key,
      kind: e.kind.name,
      name: e.name,
      savedAt: e.savedAt.millisecondsSinceEpoch.toDouble(),
      meta: jsonEncode(e.meta),
      bytes: e.bytes.toJS,
    );
    await idbRequest(store.put(record));
  });

  @override
  Future<void> remove(String scope, String key) => _run(
    'readwrite',
    (store) => idbRequest(store.delete('$scope/$key'.toJS)),
  );

  @override
  Future<Map<String, int>> counts() => _run('readonly', (store) async {
    final keys = await idbRequest(store.getAllKeys());
    final counts = <String, int>{};
    if (keys == null || !keys.isA<JSArray>()) return counts;
    for (final id in (keys as JSArray<JSString>).toDart) {
      final scope = id.toDart.split('/').first;
      counts[scope] = (counts[scope] ?? 0) + 1;
    }
    return counts;
  });

  @override
  Future<void> removeOlderThan(DateTime cutoff) => _run(
    'readwrite',
    (store) =>
        idbDeleteWhere(store, (r) => r.savedAt < cutoff.millisecondsSinceEpoch),
  );
}
