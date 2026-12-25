import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/capture_pending.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';

/// Một hồ sơ chờ gửi trên máy (bấm Xong lúc mất mạng).
class OutboxItem {
  const OutboxItem({
    required this.scope,
    required this.dossierId,
    required this.photos,
    required this.videos,
    this.cover,
  });

  final String scope;

  /// Chụp thêm cho hồ sơ này; null là hồ sơ mới.
  final int? dossierId;
  final int photos;
  final int videos;

  /// Ảnh đầu tiên, để hiện ở trang Hồ sơ.
  final Uint8List? cover;

  /// "5 ảnh và 1 video".
  String get mediaLabel => [
    if (photos > 0) '$photos ảnh',
    if (videos > 0) '$videos video',
  ].join(' và ');
}

/// Hàng chờ tự gửi của CTV: đọc các nhóm `outbox-*` trên máy, có mạng thì gửi từng hồ sơ
/// (cùng cách gửi của màn chụp, cùng mã lô nên gửi lại không tạo hồ sơ thứ hai).
class CaptureOutbox extends ChangeNotifier {
  CaptureOutbox({
    required this._store,
    required this._repository,
    required this._location,
    this.onSent,
  });

  /// Không giới hạn số ảnh khi gửi lại: màn chụp đã giới hạn lúc chụp.
  static const int _noLimit = 100000;

  final PendingMediaStore _store;
  final DossierRepository _repository;
  final LocationService _location;

  /// Gửi xong ít nhất một hồ sơ: trang Hồ sơ tải lại.
  final VoidCallback? onSent;

  List<OutboxItem> items = const [];
  bool _running = false;
  bool _again = false;
  bool _disposed = false;

  bool get sending => _running;

  /// Đọc lại hàng chờ trên máy (chỉ của người đang dùng app).
  Future<void> refresh() async {
    final found = <OutboxItem>[];
    try {
      for (final scope in (await _store.counts()).keys) {
        final parsed = parseOutboxScope(scope);
        if (parsed == null) continue;
        final entries = await _store.load(scope);
        if (entries.isEmpty) continue;
        final photos = entries.where((e) => e.kind == PendingMediaKind.photo);
        found.add(
          OutboxItem(
            scope: scope,
            dossierId: parsed.dossierId,
            photos: photos.length,
            videos: entries.length - photos.length,
            cover: photos.firstOrNull?.bytes,
          ),
        );
      }
    } on PendingMediaException {
      return;
    }
    items = found;
    _notify();
  }

  /// Gửi mọi hồ sơ đang chờ; đang gửi thì chạy thêm một lượt sau lượt này.
  /// Mất mạng giữa chừng thì dừng, để lần sau.
  Future<void> send() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    var sent = false;
    try {
      do {
        _again = false;
        await refresh();
        for (final item in items) {
          if (_disposed) return;
          final result = await _sendOne(item);
          if (result == _Result.sent) sent = true;
          if (result == _Result.offline) break;
        }
      } while (_again && !_disposed);
      await refresh();
    } finally {
      _running = false;
      if (sent && !_disposed) onSent?.call();
    }
  }

  Future<_Result> _sendOne(OutboxItem item) async {
    final parsed = parseOutboxScope(item.scope);
    if (parsed == null) return _Result.failed;
    final controller = CaptureController(
      repository: _repository,
      location: _location,
      maxPhotos: _noLimit,
      minPhotos: 0,
      maxVideos: _noLimit,
      dossierId: parsed.dossierId,
      pendingStore: _store,
    )..outboxId = parsed.id;
    try {
      await controller.restorePending();
      if (!controller.hasMedia) return _Result.failed;
      final ok = await controller.upload();
      await controller.pendingIdle;
      if (ok) return _Result.sent;
      return controller.offline ? _Result.offline : _Result.failed;
    } finally {
      controller.dispose();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

enum _Result { sent, offline, failed }
