import 'package:flutter/foundation.dart';

export 'pending_media_device_io.dart'
    if (dart.library.js_interop) 'pending_media_device_web.dart';

/// [video]: chỉ còn trong hàng chờ của bản app cũ (đã bỏ quay video). Không gửi nữa:
/// đọc ra thì bỏ qua và xoá khỏi máy.
enum PendingMediaKind { photo, video }

/// Ảnh đã chụp mà chưa tải lên, giữ trên máy để tải lại trang, app bị đóng vẫn còn.
/// [key] tăng dần theo lúc chụp: đọc ra theo thứ tự của [key] là đúng thứ tự chụp.
class PendingMediaEntry {
  const PendingMediaEntry({
    required this.scope,
    required this.key,
    required this.kind,
    required this.name,
    required this.bytes,
    required this.savedAt,
    this.meta = const {},
  });

  /// Nhóm chờ tải, vd `dossier-12`, `dossier-new`, `nt-p3`; chỉ gồm a-z, 0-9, `-`.
  final String scope;
  final String key;
  final PendingMediaKind kind;
  final String name;
  final Uint8List bytes;
  final DateTime savedAt;

  /// Giá trị JSON (chuỗi, số, bool) để dựng lại ảnh như lúc chụp: giờ, toạ độ, địa chỉ...
  final Map<String, Object?> meta;

  PendingMediaEntry copyWith({String? scope, Map<String, Object?>? meta}) =>
      PendingMediaEntry(
        scope: scope ?? this.scope,
        key: key,
        kind: kind,
        name: name,
        bytes: bytes,
        savedAt: savedAt,
        meta: meta ?? this.meta,
      );
}

/// Máy không lưu được (hết dung lượng, trình duyệt chặn); [message] là câu báo tiếng Việt.
class PendingMediaException implements Exception {
  const PendingMediaException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kho ảnh chờ tải trên máy. Ghi lỗi thì ném [PendingMediaException].
abstract interface class PendingMediaStore {
  /// Cỡ lớn nhất của một ảnh giữ được (web nhỏ hơn máy).
  int get maxBytes;

  /// Theo thứ tự [PendingMediaEntry.key].
  Future<List<PendingMediaEntry>> load(String scope);
  Future<void> put(PendingMediaEntry entry);
  Future<void> remove(String scope, String key);

  /// Số mục đang chờ của từng nhóm.
  Future<Map<String, int>> counts();

  /// Xoá mục lưu trước [cutoff] (ở mọi nhóm).
  Future<void> removeOlderThan(DateTime cutoff);
}

/// Không giữ gì (mặc định của controller trong test, chỗ không cần giữ ảnh).
class NoPendingMediaStore implements PendingMediaStore {
  const NoPendingMediaStore();

  @override
  int get maxBytes => pendingMediaNoLimit;

  @override
  Future<List<PendingMediaEntry>> load(String scope) async => const [];

  @override
  Future<void> put(PendingMediaEntry entry) async {}

  @override
  Future<void> remove(String scope, String key) async {}

  @override
  Future<Map<String, int>> counts() async => const {};

  @override
  Future<void> removeOlderThan(DateTime cutoff) async {}
}

/// Giữ trong bộ nhớ: dùng trong test, hoặc khi máy không có kho nào dùng được.
class MemoryPendingMediaStore implements PendingMediaStore {
  MemoryPendingMediaStore({
    this.maxBytes = pendingMediaNoLimit,
    this.capacity = pendingMediaNoLimit,
  });

  @override
  final int maxBytes;

  /// Tổng số byte giữ được; vượt thì ném lỗi như máy hết dung lượng.
  final int capacity;
  final Map<String, PendingMediaEntry> _items = {};

  String _id(String scope, String key) => '$scope/$key';

  @override
  Future<List<PendingMediaEntry>> load(String scope) async =>
      _items.values.where((e) => e.scope == scope).toList()
        ..sort((a, b) => a.key.compareTo(b.key));

  @override
  Future<void> put(PendingMediaEntry entry) async {
    final id = _id(entry.scope, entry.key);
    final used = _items.entries
        .where((e) => e.key != id)
        .fold<int>(0, (sum, e) => sum + e.value.bytes.length);
    if (used + entry.bytes.length > capacity) {
      throw const PendingMediaException(pendingMediaFullMessage);
    }
    _items[id] = entry;
  }

  @override
  Future<void> remove(String scope, String key) async =>
      _items.remove(_id(scope, key));

  @override
  Future<Map<String, int>> counts() async {
    final counts = <String, int>{};
    for (final e in _items.values) {
      counts[e.scope] = (counts[e.scope] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<void> removeOlderThan(DateTime cutoff) async =>
      _items.removeWhere((_, e) => e.savedAt.isBefore(cutoff));
}

const String pendingMediaFullMessage =
    'Máy hết chỗ lưu tạm: ảnh vừa chụp chưa được giữ lại. '
    'Hãy tải lên ngay, đừng tải lại trang hay đóng app.';

/// "Không giới hạn" cỡ một mục (viết số thường, không dùng `<<`: trên web phép dịch chỉ 32 bit).
const int pendingMediaNoLimit = 1000000000000;
