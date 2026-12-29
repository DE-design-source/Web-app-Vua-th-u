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

/// Ảnh nhật ký chưa tải lên được ghi xuống máy ngay khi chụp, xoá khi đã tải lên hoặc
/// người dùng bỏ: tải lại trang, chuyển app hay app bị đóng vẫn còn.
mixin NtCapturePending on ChangeNotifier {
  List<NtShot> get shots;
  set shots(List<NtShot> value);
  bool get closed;
  PendingMediaStore get pendingStore;

  /// Theo [ntPendingScope] của dự án hiện tại; đổi (nhận công trình, chọn dự án) thì chuyển ảnh chờ theo.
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
      ..moveTo(pendingScope)
      ..sync(PendingMediaKind.photo, shots, _encodeShot);
    super.notifyListeners();
  }

  /// Đưa ảnh còn giữ trên máy về lại hàng chờ, đứng trước ảnh mới chụp. Video chờ của bản
  /// app cũ (đã bỏ quay video) không đưa lại.
  Future<void> restorePending() async {
    final entries = await _keeper.restore();
    if (closed) return;
    final photos = [
      for (final e in entries)
        if (e.kind == PendingMediaKind.photo) _adopt(_decodeShot(e), e),
    ];
    if (photos.isEmpty) return;
    shots = [...photos, ...shots];
    _tell((
      text: 'Đã khôi phục ${photos.length} ảnh chưa tải lên.',
      failed: false,
    ));
  }

  /// Người dùng chọn bỏ ảnh chưa tải: xoá khỏi máy.
  Future<void> discardPending() => _keeper.discard();

  NtShot _adopt(NtShot shot, PendingMediaEntry entry) {
    _keeper.adopt(shot, entry);
    return shot;
  }

  static PendingMediaData _encodeShot(NtShot s) => (
    name: s.name,
    bytes: s.bytes,
    meta: {
      't': s.takenAt.toUtc().toIso8601String(),
      if (s.saved) 'saved': true,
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
      saved: m['saved'] == true,
    );
  }
}
