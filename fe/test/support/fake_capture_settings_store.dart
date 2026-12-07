import 'package:buildmap/core/storage/capture_settings_store.dart';

/// Cài đặt máy ảnh CTV giữ trong bộ nhớ.
class FakeCaptureSettingsStore implements CaptureSettingsStore {
  FakeCaptureSettingsStore({this.grid = false, this.saveToDevice = true});

  bool grid;
  bool saveToDevice;

  @override
  Future<bool> readCameraGrid() async => grid;

  @override
  Future<void> writeCameraGrid(bool on) async => grid = on;

  @override
  Future<bool> readSaveToDevice() async => saveToDevice;

  @override
  Future<void> writeSaveToDevice(bool on) async => saveToDevice = on;
}
