import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_capture_model.dart';

/// "Lưu ảnh vào máy": lưu ảnh nhật ký vào thư viện ảnh, mỗi ảnh một lần (tải lỗi rồi thử lại không lưu trùng).
class NtGalleryBackup {
  NtGalleryBackup(this._gallery, this._settings);

  final GallerySaver _gallery;
  final ContractorSettingsStore _settings;
  final Set<NtShot> _saved = Set<NtShot>.identity();

  /// Bật ở Tài khoản và máy có thư viện ảnh (không phải web).
  bool enabled = false;

  Future<void> load() async =>
      enabled = _gallery.isSupported && await _settings.readSaveToDevice();

  /// Câu báo khi chưa lưu được (dừng ở ảnh lỗi, lần sau thử lại); rỗng khi lưu xong hoặc đang tắt.
  Future<String> save(List<NtShot> shots) async {
    if (!enabled) return '';
    for (var k = 0; k < shots.length; k++) {
      final shot = shots[k];
      if (!_saved.add(shot)) continue;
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
}
