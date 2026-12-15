import 'dart:convert';
import 'dart:io';

import 'package:buildmap/core/storage/pending_media_store.dart';

/// Android, iOS: mỗi mục là 2 file trong thư mục dữ liệu riêng của app (không phải thư mục
/// tạm / cache mà hệ điều hành tự dọn): `<scope>/<key>.bin` (ảnh, video) và `<key>.json`.
/// Không có path_provider nên dựa vào [Directory.systemTemp]: Android trả `.../<gói>/code_cache`,
/// iOS trả `<container>/tmp`; thư mục cha là gốc dữ liệu của app.
class DevicePendingMediaStore implements PendingMediaStore {
  const DevicePendingMediaStore({this.root});

  /// Thư mục gốc; null thì tự chọn theo nền tảng (test truyền thư mục tạm).
  final Directory? root;

  @override
  int get maxBytes => pendingMediaNoLimit;

  Directory get _root => root ?? _defaultRoot();

  static Directory _defaultRoot() {
    final temp = Directory.systemTemp;
    final base = temp.parent.path;
    if (Platform.isAndroid) return Directory('$base/files/pending_media');
    if (Platform.isIOS) {
      return Directory('$base/Library/Application Support/pending_media');
    }
    return Directory('${temp.path}/buildmap_pending_media');
  }

  Directory _dir(String scope) => Directory('${_root.path}/$scope');

  @override
  Future<List<PendingMediaEntry>> load(String scope) async {
    final dir = _dir(scope);
    if (!await dir.exists()) return const [];
    final entries = <PendingMediaEntry>[];
    await for (final file in dir.list()) {
      if (file is! File || !file.path.endsWith('.json')) continue;
      final entry = await _read(scope, file);
      if (entry != null) entries.add(entry);
    }
    return entries..sort((a, b) => a.key.compareTo(b.key));
  }

  /// Mục hỏng (thiếu file ảnh, JSON lỗi) thì xoá luôn và bỏ qua.
  Future<PendingMediaEntry?> _read(String scope, File info) async {
    final key = info.uri.pathSegments.last.replaceAll('.json', '');
    final data = File('${_dir(scope).path}/$key.bin');
    try {
      final json = jsonDecode(await info.readAsString());
      if (json is! Map<String, dynamic>) throw const FormatException();
      final meta = json['meta'];
      return PendingMediaEntry(
        scope: scope,
        key: key,
        kind: json['kind'] == 'video'
            ? PendingMediaKind.video
            : PendingMediaKind.photo,
        name: '${json['name'] ?? key}',
        bytes: await data.readAsBytes(),
        savedAt:
            DateTime.tryParse('${json['saved_at']}') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        meta: meta is Map<String, dynamic> ? meta : const {},
      );
    } on Exception {
      await remove(scope, key);
      return null;
    }
  }

  @override
  Future<void> put(PendingMediaEntry entry) async {
    final dir = _dir(entry.scope);
    final base = '${dir.path}/${entry.key}';
    try {
      await dir.create(recursive: true);
      final info = jsonEncode({
        'kind': entry.kind.name,
        'name': entry.name,
        'saved_at': entry.savedAt.toUtc().toIso8601String(),
        'meta': entry.meta,
      });
      // Ghi ra file .tmp rồi đổi tên: app bị tắt giữa chừng không để lại file dở.
      await File('$base.bin.tmp').writeAsBytes(entry.bytes, flush: true);
      await File('$base.bin.tmp').rename('$base.bin');
      await File('$base.json.tmp').writeAsString(info, flush: true);
      await File('$base.json.tmp').rename('$base.json');
    } on FileSystemException catch (e) {
      throw PendingMediaException(
        e.osError?.errorCode == 28
            ? pendingMediaFullMessage
            : 'Máy không lưu tạm được ảnh, video vừa chụp. '
                  'Hãy tải lên ngay, đừng đóng app.',
      );
    }
  }

  @override
  Future<void> remove(String scope, String key) async {
    for (final end in const ['json', 'bin', 'json.tmp', 'bin.tmp']) {
      final file = File('${_dir(scope).path}/$key.$end');
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<Map<String, int>> counts() async {
    final counts = <String, int>{};
    if (!await _root.exists()) return counts;
    await for (final dir in _root.list()) {
      if (dir is! Directory) continue;
      final scope = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      final n = await dir.list().where((f) => f.path.endsWith('.json')).length;
      if (n > 0) counts[scope] = n;
    }
    return counts;
  }

  @override
  Future<void> removeOlderThan(DateTime cutoff) async {
    if (!await _root.exists()) return;
    await for (final dir in _root.list()) {
      if (dir is! Directory) continue;
      final scope = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
      for (final info in await dir.list().toList()) {
        if (info is! File || !info.path.endsWith('.json')) continue;
        final key = info.uri.pathSegments.last.replaceAll('.json', '');
        // Đọc giờ lưu trong JSON, không đọc ảnh / video.
        final saved = RegExp(r'"saved_at":"([^"]+)"')
            .firstMatch(await info.readAsString())
            ?.group(1);
        final at = DateTime.tryParse(saved ?? '');
        if (at == null || at.isBefore(cutoff)) await remove(scope, key);
      }
    }
  }
}
