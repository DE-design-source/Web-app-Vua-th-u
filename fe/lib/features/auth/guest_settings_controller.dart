import 'package:buildmap/core/storage/capture_settings_store.dart';
import 'package:flutter/foundation.dart';

/// Trang Cài đặt của khách: lưới căn khung, lưu ảnh vào máy (lưu ngay trên máy, không cần đăng nhập).
class GuestSettingsController extends ChangeNotifier {
  GuestSettingsController(this._store, {required this.canSaveToDevice});

  final CaptureSettingsStore _store;

  /// false trên web: không có thư viện ảnh để lưu.
  final bool canSaveToDevice;
  bool _disposed = false;

  bool isLoading = true;
  bool cameraGrid = false;
  bool saveToDevice = true;

  Future<void> load() async {
    cameraGrid = await _store.readCameraGrid();
    saveToDevice = await _store.readSaveToDevice();
    isLoading = false;
    _notify();
  }

  /// false khi máy không lưu được: công tắc trở lại như cũ.
  Future<bool> setCameraGrid(bool on) async {
    cameraGrid = on;
    _notify();
    final ok = await _write(() => _store.writeCameraGrid(on));
    if (!ok) cameraGrid = !on;
    _notify();
    return ok;
  }

  /// false khi máy không lưu được: công tắc trở lại như cũ.
  Future<bool> setSaveToDevice(bool on) async {
    saveToDevice = on;
    _notify();
    final ok = await _write(() => _store.writeSaveToDevice(on));
    if (!ok) saveToDevice = !on;
    _notify();
    return ok;
  }

  static Future<bool> _write(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } on Exception {
      return false;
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
