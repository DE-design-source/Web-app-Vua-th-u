import 'dart:async';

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

  void setCameraGrid(bool on) {
    cameraGrid = on;
    _notify();
    unawaited(_store.writeCameraGrid(on));
  }

  void setSaveToDevice(bool on) {
    saveToDevice = on;
    _notify();
    unawaited(_store.writeSaveToDevice(on));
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
