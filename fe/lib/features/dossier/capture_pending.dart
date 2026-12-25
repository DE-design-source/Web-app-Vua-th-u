import 'dart:convert';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/storage/pending_media_keeper.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/core/utils/request_id.dart';
import 'package:buildmap/features/dossier/shot_model.dart';
import 'package:flutter/foundation.dart';

/// Câu báo về ảnh giữ trên máy; [failed] là lỗi (đỏ).
typedef CaptureNotice = ({String text, bool failed});

/// Nhóm lưu trên máy của màn chụp hồ sơ: theo mã hồ sơ, hồ sơ mới chung một nhóm.
String capturePendingScope(int? dossierId) =>
    dossierId == null ? 'dossier-new' : 'dossier-$dossierId';

/// Đầu tên nhóm của hàng chờ tự gửi (bấm Xong lúc mất mạng).
const String captureOutboxPrefix = 'outbox-';

/// Nhóm hàng chờ tự gửi: `outbox-new-<mã>` (hồ sơ mới) hoặc `outbox-<mã hồ sơ>-<mã>`.
String captureOutboxScope(int? dossierId, String id) =>
    '$captureOutboxPrefix${dossierId ?? 'new'}-$id';

/// Đọc lại nhóm hàng chờ tự gửi; null khi [scope] không phải nhóm đó.
({int? dossierId, String id})? parseOutboxScope(String scope) {
  final m = RegExp(r'^outbox-(new|\d+)-([a-z0-9]+)$').firstMatch(scope);
  if (m == null) return null;
  return (dossierId: int.tryParse(m.group(1)!), id: m.group(2)!);
}

/// Ảnh, video chưa tải lên được ghi xuống máy ngay khi vào hàng chờ, xoá khi đã tải lên hoặc
/// người dùng bỏ: tải lại trang, chuyển app (Zalo) hay app bị đóng vẫn còn.
mixin CapturePending on ChangeNotifier {
  List<ShotModel> get shots;
  set shots(List<ShotModel> value);
  List<UploadFile> get videos;
  set videos(List<UploadFile> value);
  int? get dossierId;
  bool get closed;
  bool get hasMedia;
  PendingMediaStore get pendingStore;

  /// Mã của lô tạo hồ sơ: gửi lại (kể cả sau khi tải lại trang) thì máy chủ không tạo hồ sơ thứ hai.
  String createRequestId = newRequestId();

  /// Có thì ảnh, video nằm ở hàng chờ tự gửi [captureOutboxScope] thay vì nhóm của màn chụp.
  String? outboxId;

  /// Lần tải vừa rồi hỏng vì mất mạng hay mạng quá chậm (không phải máy chủ từ chối).
  bool offline = false;

  /// Có lần ghi xuống máy bị lỗi: không chắc máy giữ đủ ảnh, video.
  bool _unsaved = false;

  String get pendingScope => switch (outboxId) {
    final id? => captureOutboxScope(dossierId, id),
    null => capturePendingScope(dossierId),
  };

  CaptureNotice? _notice;

  /// "2 ảnh và 1 video" chưa gửi; rỗng khi không có gì.
  String get mediaLabel => _label(shots.length, videos.length);

  static String _label(int photos, int clips) => [
    if (photos > 0) '$photos ảnh',
    if (clips > 0) '$clips video',
  ].join(' và ');

  late final PendingMediaKeeper _keeper = PendingMediaKeeper(
    pendingStore,
    pendingScope,
    onProblem: (text) {
      _unsaved = true;
      _tell((text: text, failed: true));
    },
  );

  /// Xong khi mọi lệnh ghi / xoá đã chạy xong (dùng trong test).
  Future<void> get pendingIdle => _keeper.idle;

  /// Câu báo chờ hiện; lấy ra thì xoá.
  CaptureNotice? takeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  void _tell(CaptureNotice notice) {
    _notice = notice;
    if (!closed) notifyListeners();
  }

  @override
  void notifyListeners() {
    _keeper
      ..moveTo(pendingScope)
      ..sync(PendingMediaKind.photo, shots, _encodeShot)
      ..sync(
        PendingMediaKind.video,
        videos,
        (v) => (name: v.name, bytes: v.bytes, meta: const {}),
      );
    super.notifyListeners();
  }

  /// Đưa ảnh, video còn giữ trên máy của hồ sơ này về lại hàng chờ, đứng trước ảnh mới chụp.
  Future<void> restorePending() async {
    final entries = await _keeper.restore();
    if (closed || entries.isEmpty) return;
    final photos = <ShotModel>[];
    final clips = <UploadFile>[];
    // Mã của lô tạo hồ sơ lấy theo ảnh cũ nhất: lô đó mới là lô có thể đã tới máy chủ.
    final rids = entries.map((e) => e.meta['rid']).whereType<String>();
    if (rids.firstOrNull case final rid? when dossierId == null) {
      createRequestId = rid;
    }
    for (final e in entries) {
      final Object item = e.kind == PendingMediaKind.video
          ? UploadFile(name: e.name, bytes: e.bytes)
          : _decodeShot(e);
      _keeper.adopt(item, e);
      if (item is UploadFile) clips.add(item);
      if (item is ShotModel) photos.add(item);
    }
    shots = [...photos, ...shots];
    videos = [...clips, ...videos];
    final label = _label(photos.length, clips.length);
    _tell((text: 'Đã khôi phục $label chưa tải lên.', failed: false));
  }

  /// Mất mạng lúc gửi: chuyển ảnh, video còn lại sang hàng chờ tự gửi, chờ ghi xong.
  /// false khi máy chưa giữ được đủ (hết chỗ, video quá lớn): màn chụp giữ nguyên để gửi tay.
  Future<bool> keepForLater() async {
    if (_unsaved || !hasMedia) return false;
    outboxId ??= dossierId == null ? createRequestId : newRequestId();
    notifyListeners();
    await _keeper.idle;
    return !_unsaved;
  }

  /// Người dùng chọn bỏ ảnh, video chưa tải: xoá khỏi máy.
  Future<void> discardPending() => _keeper.discard();

  PendingMediaData _encodeShot(ShotModel s) {
    final p = s.position;
    final fingerprint = s.fingerprint;
    return (
      name: s.name,
      bytes: s.bytes,
      meta: {
        if (s.takenAt case final t?) 't': t.toUtc().toIso8601String(),
        if (p != null) ...{'lat': p.lat, 'lng': p.lng, 'acc': p.accuracy},
        if (s.address.isNotEmpty) 'addr': s.address,
        if (fingerprint != null) 'fp': base64Encode(fingerprint),
        if (dossierId == null) 'rid': createRequestId,
      },
    );
  }

  static ShotModel _decodeShot(PendingMediaEntry e) {
    final m = e.meta;
    final lat = m['lat'];
    final lng = m['lng'];
    final acc = m['acc'];
    final fp = m['fp'];
    return ShotModel(
      name: e.name,
      bytes: e.bytes,
      takenAt: DateTime.tryParse('${m['t'] ?? ''}'),
      position: lat is num && lng is num
          ? DevicePosition(
              lat: lat.toDouble(),
              lng: lng.toDouble(),
              accuracy: acc is num ? acc.toDouble() : 0,
            )
          : null,
      address: m['addr'] is String ? '${m['addr']}' : '',
      fingerprint: fp is String ? base64Decode(fp) : null,
    );
  }
}
