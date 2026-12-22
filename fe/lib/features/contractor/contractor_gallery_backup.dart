import 'package:flutter/foundation.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';

/// "Lưu ảnh vào máy": lưu ảnh nhật ký vào thư viện ảnh, mỗi ảnh một lần (tải lỗi rồi thử lại, mở lại app
/// không lưu trùng: ảnh khôi phục mang cờ [NtShot.saved]).
class NtGalleryBackup {
  NtGalleryBackup(this._gallery, this._settings);

  final GallerySaver _gallery;
  final ContractorSettingsStore _settings;
  final Set<NtShot> _saved = Set<NtShot>.identity();

  /// Bật ở Tài khoản và máy có thư viện ảnh (không phải web).
  bool enabled = false;

  Future<void> load() async =>
      // Web (kể cả Chrome Android tự tải ảnh cho CTV): nhật ký nhà thầu không tự lưu, giữ như cũ.
      enabled =
          !kIsWeb && _gallery.isSupported && await _settings.readSaveToDevice();

  /// Câu báo khi chưa lưu được (dừng ở ảnh lỗi, lần sau thử lại); rỗng khi lưu xong hoặc đang tắt.
  Future<String> save(List<NtShot> shots) async {
    if (!enabled) return '';
    for (var k = 0; k < shots.length; k++) {
      final shot = shots[k];
      if (shot.saved || !_saved.add(shot)) continue;
      try {
        await _gallery.saveImage(
          shot.bytes,
          name: 'vuathau-${shot.takenAt.millisecondsSinceEpoch}-${k + 1}',
        );
      } on GallerySaveException catch (e) {
        _saved.remove(shot);
        return 'Chưa lưu được ảnh vào máy: ${e.message}';
      }
    }
    return '';
  }

  /// Ảnh vừa lưu xong mà chưa mang cờ: đổi sang bản có cờ (kho chờ ghi đè đúng chỗ); null khi không có.
  List<NtShot>? flag(List<NtShot> shots) {
    bool fresh(NtShot s) => !s.saved && _saved.contains(s);
    if (!shots.any(fresh)) return null;
    return [for (final s in shots) fresh(s) ? s.markSaved() : s];
  }
}
