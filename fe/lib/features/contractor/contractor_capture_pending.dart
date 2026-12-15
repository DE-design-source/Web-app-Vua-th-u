import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/storage/pending_media_keeper.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';
import 'package:flutter/foundation.dart';

/// Câu báo về ảnh giữ trên máy; [failed] là lỗi (đỏ).
typedef NtPendingNotice = ({String text, bool failed});

/// Nhóm lưu trên máy theo chỗ mở màn chụp: dự án, công trình, hoặc chưa chọn dự án.
String ntPendingScope(int? projectId, int? siteId) => projectId != null
    ? 'nt-p$projectId'
    : siteId != null
    ? 'nt-s$siteId'
    : 'nt-new';

/// Ảnh, video nhật ký chưa tải lên được ghi xuống máy ngay khi chụp, xoá khi đã tải lên hoặc
/// người dùng bỏ: tải lại trang, chuyển app hay app bị đóng vẫn còn.
mixin NtCapturePending on ChangeNotifier {
  List<NtShot> get shots;
  set shots(List<NtShot> value);
  List<UploadFile> get videos;
  set videos(List<UploadFile> value);
  bool get closed;
  PendingMediaStore get pendingStore;

  /// Theo [ntPendingScope] lúc mở màn; chọn dự án sau đó không đổi nhóm.
  String get pendingScope;

  NtPendingNotice? _notice;

  late final PendingMediaKeeper _keeper = PendingMediaKeeper(
    pendingStore,
    pendingScope,
    onProblem: (text) => _tell((text: text, failed: true)),
  );

  /// Xong khi mọi lệnh ghi / xoá đã chạy xong (dùng trong test).
  Future<void> get pendingIdle => _keeper.idle;

  NtPendingNotice? takeNotice() {
    final notice = _notice;
    _notice = null;
    return notice;
  }

  void _tell(NtPendingNotice notice) {
    _notice = notice;
    if (!closed) notifyListeners();
  }

  @override
  void notifyListeners() {
    _keeper
      ..sync(PendingMediaKind.photo, shots, _encodeShot)
      ..sync(
        PendingMediaKind.video,
        videos,
        (v) => (name: v.name, bytes: v.bytes, meta: const {}),
      );
    super.notifyListeners();
  }

  /// Đưa ảnh, video còn giữ trên máy về lại hàng chờ, đứng trước ảnh mới chụp.
  Future<void> restorePending() async {
    final entries = await _keeper.restore();
    if (closed || entries.isEmpty) return;
    final photos = <NtShot>[];
    final clips = <UploadFile>[];
    for (final e in entries) {
      final Object item = e.kind == PendingMediaKind.video
          ? UploadFile(name: e.name, bytes: e.bytes)
          : _decodeShot(e);
      _keeper.adopt(item, e);
      if (item is UploadFile) clips.add(item);
      if (item is NtShot) photos.add(item);
    }
    shots = [...photos, ...shots];
    videos = [...clips, ...videos];
    final label = [
      if (photos.isNotEmpty) '${photos.length} ảnh',
      if (clips.isNotEmpty) '${clips.length} video',
    ].join(' và ');
    _tell((text: 'Đã khôi phục $label chưa tải lên.', failed: false));
  }

  /// Người dùng chọn bỏ ảnh, video chưa tải: xoá khỏi máy.
  Future<void> discardPending() => _keeper.discard();

  static PendingMediaData _encodeShot(NtShot s) => (
    name: s.name,
    bytes: s.bytes,
    meta: {
      't': s.takenAt.toUtc().toIso8601String(),
      'lat': ?s.lat,
      'lng': ?s.lng,
      if (s.address.isNotEmpty) 'addr': s.address,
    },
  );

  static NtShot _decodeShot(PendingMediaEntry e) {
    final m = e.meta;
    final lat = m['lat'];
    final lng = m['lng'];
    return NtShot(
      name: e.name,
      bytes: e.bytes,
      takenAt: DateTime.tryParse('${m['t'] ?? ''}') ?? e.savedAt,
      lat: lat is num ? lat.toDouble() : null,
      lng: lng is num ? lng.toDouble() : null,
      address: m['addr'] is String ? '${m['addr']}' : '',
    );
  }
}
