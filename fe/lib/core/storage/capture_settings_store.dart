import 'package:shared_preferences/shared_preferences.dart';

/// Cài đặt máy ảnh của CTV và khách trên máy này: lưới căn khung, lưu ảnh vào máy.
abstract interface class CaptureSettingsStore {
  Future<bool> readCameraGrid();
  Future<void> writeCameraGrid(bool on);

  /// "Lưu ảnh vào máy": ảnh có dấu thời gian lưu vào thư viện ảnh ngay khi chụp. Mặc định bật.
  Future<bool> readSaveToDevice();
  Future<void> writeSaveToDevice(bool on);
}

class DeviceCaptureSettingsStore implements CaptureSettingsStore {
  const DeviceCaptureSettingsStore();

  static const String _gridKey = 'ctv_camera_grid';
  static const String _saveKey = 'ctv_save_device';

  @override
  Future<bool> readCameraGrid() async =>
      (await SharedPreferences.getInstance()).getBool(_gridKey) ?? false;

  @override
  Future<void> writeCameraGrid(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_gridKey, on);

  @override
  Future<bool> readSaveToDevice() async =>
      (await SharedPreferences.getInstance()).getBool(_saveKey) ?? true;

  @override
  Future<void> writeSaveToDevice(bool on) async =>
      (await SharedPreferences.getInstance()).setBool(_saveKey, on);
}
