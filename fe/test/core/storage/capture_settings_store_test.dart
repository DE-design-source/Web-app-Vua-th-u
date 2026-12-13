import 'package:buildmap/core/storage/capture_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('mặc định: bật lưới, bật lưu ảnh vào máy', () async {
    SharedPreferences.setMockInitialValues({});
    const store = DeviceCaptureSettingsStore();
    expect(await store.readCameraGrid(), isTrue);
    expect(await store.readSaveToDevice(), isTrue);
  });

  test('ghi rồi đọc lại', () async {
    SharedPreferences.setMockInitialValues({});
    const store = DeviceCaptureSettingsStore();
    await store.writeCameraGrid(false);
    expect(await store.readCameraGrid(), isFalse);
    await store.writeCameraGrid(true);
    await store.writeSaveToDevice(false);
    expect(await store.readCameraGrid(), isTrue);
    expect(await store.readSaveToDevice(), isFalse);
  });
}
