import 'package:buildmap/core/storage/pending_media_store.dart';

/// Chủ của ảnh chờ tải khi chưa đăng nhập (khách).
const String pendingMediaGuest = 'guest';

/// Mã chủ ảnh chờ của tài khoản [userId]; null là khách.
String pendingMediaOwnerOf(int? userId) =>
    userId == null ? pendingMediaGuest : 'u$userId';

/// Kho ảnh chờ dùng chung một máy cho nhiều tài khoản: mỗi mục ghi kèm người chụp
/// (meta [ownerKey]), chỉ đọc ra mục của người đang dùng app ([owner]).
/// Ảnh khách chụp (hoặc mục cũ chưa ghi chủ) thì người vừa đăng nhập nhận luôn.
/// Màn chụp CTV và nhà thầu đều đi qua kho này nên cùng được lọc. Video chờ tải của bản app
/// cũ (đã bỏ quay video) không đọc ra, không đếm, và bị xoá khỏi máy khi đọc tới.
class OwnedPendingMediaStore implements PendingMediaStore {
  OwnedPendingMediaStore(this._inner, {required this._owner});

  static const String ownerKey = 'owner';

  final PendingMediaStore _inner;
  final String Function() _owner;

  @override
  int get maxBytes => _inner.maxBytes;

  static String _ownerOf(PendingMediaEntry e) => switch (e.meta[ownerKey]) {
    final String owner when owner.isNotEmpty => owner,
    _ => pendingMediaGuest,
  };

  static PendingMediaEntry _stamp(PendingMediaEntry e, String owner) =>
      e.copyWith(meta: {...e.meta, ownerKey: owner});

  @override
  Future<List<PendingMediaEntry>> load(String scope) async {
    final owner = _owner();
    final mine = <PendingMediaEntry>[];
    for (final e in await _inner.load(scope)) {
      final by = _ownerOf(e);
      if (e.kind == PendingMediaKind.video) {
        await _inner.remove(scope, e.key);
      } else if (by == owner) {
        mine.add(e);
      } else if (by == pendingMediaGuest) {
        // Khách chụp rồi đăng nhập: ảnh thành của tài khoản vừa vào.
        final claimed = _stamp(e, owner);
        await _inner.put(claimed);
        mine.add(claimed);
      }
    }
    return mine;
  }

  @override
  Future<void> put(PendingMediaEntry entry) =>
      _inner.put(_stamp(entry, _owner()));

  @override
  Future<void> remove(String scope, String key) => _inner.remove(scope, key);

  /// Chỉ đếm mục người đang dùng app được thấy (của mình hoặc của khách).
  @override
  Future<Map<String, int>> counts() async {
    final owner = _owner();
    final counts = <String, int>{};
    for (final scope in (await _inner.counts()).keys) {
      final n = (await _inner.load(scope)).where((e) {
        final by = _ownerOf(e);
        final visible = by == owner || by == pendingMediaGuest;
        return visible && e.kind == PendingMediaKind.photo;
      }).length;
      if (n > 0) counts[scope] = n;
    }
    return counts;
  }

  @override
  Future<void> removeOlderThan(DateTime cutoff) =>
      _inner.removeOlderThan(cutoff);

  /// Xoá mọi ảnh chờ tải của [owner] ở mọi nhóm (hồ sơ CTV, dự án nhà thầu `nt-*`):
  /// đăng xuất chủ động, xoá tài khoản.
  Future<void> removeOwnedBy(String owner) async {
    for (final scope in (await _inner.counts()).keys) {
      for (final e in await _inner.load(scope)) {
        if (_ownerOf(e) == owner) await _inner.remove(scope, e.key);
      }
    }
  }

  /// Xoá mọi mục của nhóm [scope] mà người đang dùng app được thấy (nút "Bỏ" ở lời nhắc).
  Future<void> removeScope(String scope) async {
    for (final e in await load(scope)) {
      await _inner.remove(scope, e.key);
    }
  }
}
