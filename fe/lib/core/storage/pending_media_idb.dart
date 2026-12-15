import 'dart:async';
import 'dart:js_interop';

/// Phần IndexedDB mà kho ảnh chờ tải trên web cần (không dùng package:web).
const String pendingMediaDbName = 'buildmap_pending_media';
const String pendingMediaStoreName = 'media';

@JS('indexedDB')
external IdbFactory? get _indexedDb;

@JS('navigator.storage')
external StorageManager? get _storageManager;

extension type StorageManager._(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> persist();
}

extension type IdbFactory._(JSObject _) implements JSObject {
  external IdbRequest open(String name, int version);
}

extension type IdbRequest._(JSObject _) implements JSObject {
  external JSAny? get result;
  external DomError? get error;
  external set onsuccess(JSFunction? f);
  external set onerror(JSFunction? f);
  external set onupgradeneeded(JSFunction? f);
}

extension type DomError._(JSObject _) implements JSObject {
  external String get name;
}

extension type DomStringList._(JSObject _) implements JSObject {
  external bool contains(String value);
}

extension type IdbDatabase._(JSObject _) implements JSObject {
  external IdbTransaction transaction(JSAny stores, String mode);
  external DomStringList get objectStoreNames;
  external IdbObjectStore createObjectStore(String name, JSObject options);
}

extension type IdbStoreOptions._(JSObject _) implements JSObject {
  external factory IdbStoreOptions({String keyPath});
}

extension type IdbTransaction._(JSObject _) implements JSObject {
  external IdbObjectStore objectStore(String name);
  external DomError? get error;
  external set oncomplete(JSFunction? f);
  external set onerror(JSFunction? f);
  external set onabort(JSFunction? f);
}

extension type IdbObjectStore._(JSObject _) implements JSObject {
  external IdbRequest put(JSAny value);
  external IdbRequest delete(JSAny key);
  external IdbRequest getAll([JSAny? query]);
  external IdbRequest getAllKeys([JSAny? query]);
  external IdbRequest openCursor([JSAny? query]);
}

@JS('IDBKeyRange')
extension type IdbKeyRange._(JSObject _) implements JSObject {
  external static IdbKeyRange bound(String lower, String upper);
}

extension type IdbCursor._(JSObject _) implements JSObject {
  external IdbRecord get value;
  external IdbRequest delete();
  @JS('continue')
  external void next();
}

extension type IdbRecord._(JSObject _) implements JSObject {
  external factory IdbRecord({
    String id,
    String scope,
    String key,
    String kind,
    String name,
    double savedAt,
    String meta,
    JSUint8Array bytes,
  });
  external String get scope;
  external String get key;
  external String get kind;
  external String get name;
  external double get savedAt;
  external String get meta;
  external JSUint8Array get bytes;
}

/// IndexedDB báo lỗi; [quota] là hết hạn mức lưu của trang.
class IdbFailure implements Exception {
  const IdbFailure(this.name);

  final String name;
  bool get quota => name == 'QuotaExceededError';
}

Future<JSAny?> idbRequest(IdbRequest request) {
  final done = Completer<JSAny?>();
  request.onsuccess = ((JSAny _) => done.complete(request.result)).toJS;
  request.onerror = ((JSAny _) {
    if (!done.isCompleted) {
      done.completeError(IdbFailure(request.error?.name ?? 'UnknownError'));
    }
  }).toJS;
  return done.future;
}

/// Xong khi giao dịch đã ghi hẳn (hết hạn mức có thể chỉ báo lúc này).
Future<void> idbDone(IdbTransaction tx) {
  final done = Completer<void>();
  void fail(JSAny _) {
    if (!done.isCompleted) {
      done.completeError(IdbFailure(tx.error?.name ?? 'AbortError'));
    }
  }

  tx.oncomplete = ((JSAny _) => done.complete()).toJS;
  tx.onerror = fail.toJS;
  tx.onabort = fail.toJS;
  return done.future;
}

/// Mở (tạo lần đầu) cơ sở dữ liệu; xin trình duyệt giữ lâu dài để đỡ bị dọn khi máy đầy.
Future<IdbDatabase> openPendingMediaDb() async {
  final factory = _indexedDb;
  if (factory == null) throw const IdbFailure('NotSupportedError');
  final request = factory.open(pendingMediaDbName, 1);
  request.onupgradeneeded = ((JSAny _) {
    final db = request.result as IdbDatabase;
    if (!db.objectStoreNames.contains(pendingMediaStoreName)) {
      db.createObjectStore(
        pendingMediaStoreName,
        IdbStoreOptions(keyPath: 'id'),
      );
    }
  }).toJS;
  final db = await idbRequest(request) as IdbDatabase;
  unawaited(_persist());
  return db;
}

Future<void> _persist() async {
  try {
    await _storageManager?.persist().toDart;
  } on Object catch (_) {
    // Trình duyệt không hỗ trợ / từ chối: vẫn lưu được, chỉ dễ bị dọn hơn.
    return;
  }
}

/// Duyệt mọi bản ghi, xoá bản ghi thoả [drop].
Future<void> idbDeleteWhere(
  IdbObjectStore store,
  bool Function(IdbRecord record) drop,
) {
  final done = Completer<void>();
  final request = store.openCursor();
  request.onsuccess = ((JSAny _) {
    final cursor = request.result as IdbCursor?;
    if (cursor == null) {
      done.complete();
      return;
    }
    if (drop(cursor.value)) cursor.delete();
    cursor.next();
  }).toJS;
  request.onerror = ((JSAny _) {
    if (!done.isCompleted) {
      done.completeError(IdbFailure(request.error?.name ?? 'UnknownError'));
    }
  }).toJS;
  return done.future;
}
