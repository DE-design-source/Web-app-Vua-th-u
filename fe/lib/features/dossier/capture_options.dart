import 'package:buildmap/core/storage/capture_settings_store.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:flutter/foundation.dart';

/// Cài đặt máy ảnh trên máy: lưới căn khung; khi có [gallery] (khách) thì lưu ảnh vừa chụp vào máy.
class CaptureOptions extends ChangeNotifier {
  CaptureOptions({this.settings, this.gallery});

  final CaptureSettingsStore? settings;
  final GallerySaver? gallery;
  bool _disposed = false;

  bool grid = false;
  bool saveToDevice = false;

  Future<void> load() async {
    final store = settings;
    if (store == null) return;
    grid = await store.readCameraGrid();
    saveToDevice =
        (gallery?.isSupported ?? false) && await store.readSaveToDevice();
    if (!_disposed) notifyListeners();
  }

  /// Câu báo khi chưa lưu được; rỗng khi lưu xong hoặc đang tắt.
  Future<String> save(Uint8List bytes, DateTime takenAt) async {
    final saver = gallery;
    if (!saveToDevice || saver == null) return '';
    try {
      await saver.saveImage(
        bytes,
        name: 'vuathau-${takenAt.millisecondsSinceEpoch}',
      );
      return '';
    } on GallerySaveException catch (e) {
      return 'Chưa lưu được ảnh vào máy: ${e.message}';
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
