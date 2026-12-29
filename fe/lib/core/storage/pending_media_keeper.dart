import 'dart:async';
import 'dart:math' as math;

import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:flutter/foundation.dart';

/// Phần lưu của một ảnh: tên, dữ liệu và thông tin để dựng lại.
typedef PendingMediaData = ({
  String name,
  Uint8List bytes,
  Map<String, Object?> meta,
});

/// Giữ hàng chờ tải của một màn chụp khớp với kho trên máy: gọi [sync] sau mỗi lần danh sách
/// đổi; mục mới thì ghi, mục bị bỏ (đã tải lên, người dùng bỏ) thì xoá. Mọi lệnh ghi / xoá
/// chạy lần lượt theo thứ tự gọi.
class PendingMediaKeeper {
  PendingMediaKeeper(this._store, this._scope, {required this.onProblem});

  /// Mục lưu quá 7 ngày thì dọn khi mở màn chụp.
  static const Duration keepFor = Duration(days: 7);

  final PendingMediaStore _store;
  String _scope;

  /// Ghi lỗi (hết chỗ, ảnh quá lớn): câu báo cho người dùng.
  final void Function(String message) onProblem;

  final Map<Object, String> _keys = Map.identity();
  final Map<PendingMediaKind, List<Object>> _last = {};
  Future<void> _tail = Future.value();
  int _lastMicros = 0;
  final math.Random _random = math.Random();
  bool _closed = false;

  String get scope => _scope;

  /// Xong khi mọi lệnh ghi / xoá đã gửi xong (dùng trong test).
  Future<void> get idle => _tail;

  void _enqueue(Future<void> Function() job) {
    _tail = _tail.then((_) async {
      try {
        await job();
      } on Exception catch (e) {
        onProblem(_message(e));
      }
    });
  }

  static String _message(Exception e) => e is PendingMediaException
      ? e.message
      : 'Máy không lưu tạm được ảnh. Hãy tải lên ngay.';

  String _newKey() {
    _lastMicros = math.max(
      DateTime.now().microsecondsSinceEpoch,
      _lastMicros + 1,
    );
    // Đuôi ngẫu nhiên: hai màn chụp (hai lần mở app) không trùng key dù cùng micro giây.
    final tail = _random.nextInt(0x7fffffff).toRadixString(16).padLeft(8, '0');
    return '${_lastMicros.toString().padLeft(17, '0')}-$tail';
  }

  /// Đọc ảnh đang chờ của nhóm này (bỏ mục quá [keepFor]), trừ mục đã có trong hàng chờ.
  /// Video chờ của bản app cũ (đã bỏ quay video) không gửi được nữa: xoá khỏi máy.
  /// Gọi [adopt] cho từng mục dựng lại được trước lần [sync] kế tiếp.
  Future<List<PendingMediaEntry>> restore() async {
    await _tail;
    try {
      await _store.removeOlderThan(DateTime.now().toUtc().subtract(keepFor));
      final entries = await _store.load(_scope);
      for (final e in entries.where((e) => e.kind == PendingMediaKind.video)) {
        await _store.remove(_scope, e.key);
      }
      final known = _keys.values.toSet();
      return [
        for (final e in entries)
          if (!known.contains(e.key) && e.kind == PendingMediaKind.photo) e,
      ];
    } on Exception catch (e) {
      onProblem(_message(e));
      return const [];
    }
  }

  /// [item] dựng lại từ [entry]: đã có trong kho, không ghi lại.
  void adopt(Object item, PendingMediaEntry entry) => _keys[item] = entry.key;

  /// So [items] với lần trước: ghi mục mới, xoá mục đã bỏ. Danh sách giữ nguyên độ dài mà
  /// một mục được thay (vd. điền địa chỉ) thì ghi đè đúng chỗ, giữ thứ tự.
  void sync<T extends Object>(
    PendingMediaKind kind,
    List<T> items,
    PendingMediaData Function(T item) encode,
  ) {
    if (_closed) return;
    final before = _last[kind] ?? const [];
    _last[kind] = List.of(items);
    final now = Set<Object>.identity()..addAll(items);
    for (var i = 0; i < before.length; i++) {
      final old = before[i];
      if (now.contains(old)) continue;
      final key = _keys.remove(old);
      if (key == null) continue;
      final same = before.length == items.length ? items[i] : null;
      if (same != null && !_keys.containsKey(same)) {
        _keys[same] = key;
        _put(kind, key, encode(same));
      } else {
        final scope = _scope;
        _enqueue(() => _store.remove(scope, key));
      }
    }
    for (final item in items) {
      if (_keys.containsKey(item)) continue;
      final key = _newKey();
      _keys[item] = key;
      _put(kind, key, encode(item));
    }
  }

  void _put(PendingMediaKind kind, String key, PendingMediaData data) {
    final size = data.bytes.length;
    if (size > _store.maxBytes) {
      onProblem(
        'Ảnh ${(size / (1024 * 1024)).ceil()} MB quá lớn để giữ lại khi trang '
        'tải lại hoặc app bị đóng (tối đa ${_store.maxBytes ~/ (1024 * 1024)} MB). '
        'Hãy tải lên ngay.',
      );
      return;
    }
    final entry = PendingMediaEntry(
      scope: _scope,
      key: key,
      kind: kind,
      name: data.name,
      bytes: data.bytes,
      savedAt: DateTime.now().toUtc(),
      meta: data.meta,
    );
    _enqueue(() => _store.put(entry));
  }

  /// Chuyển các mục đang chờ sang nhóm [to] (vd. hồ sơ mới vừa được tạo, có mã).
  void moveTo(String to) {
    if (_closed || to == _scope) return;
    final from = _scope;
    _scope = to;
    _enqueue(() async {
      for (final e in await _store.load(from)) {
        await _store.put(e.copyWith(scope: to));
        await _store.remove(from, e.key);
      }
    });
  }

  /// Người dùng bỏ hết ảnh chưa tải: xoá cả nhóm, không ghi gì thêm.
  Future<void> discard() async {
    _closed = true;
    final scope = _scope;
    _enqueue(() async {
      for (final e in await _store.load(scope)) {
        await _store.remove(scope, e.key);
      }
    });
    await _tail;
  }
}
