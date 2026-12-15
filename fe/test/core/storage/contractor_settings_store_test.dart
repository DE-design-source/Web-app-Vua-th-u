import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = DeviceContractorSettingsStore();

  test('lưới camera mặc định bật, tắt rồi đọc lại được', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await store.readCameraGrid(), isTrue);
    await store.writeCameraGrid(false);
    expect(await store.readCameraGrid(), isFalse);
  });

  test('lưu ảnh vào máy mặc định bật, tắt rồi đọc lại được', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await store.readSaveToDevice(), isTrue);
    await store.writeSaveToDevice(false);
    expect(await store.readSaveToDevice(), isFalse);
    expect(await store.readCameraGrid(), isTrue);
  });

  test('chủ nhà lưu theo từng dự án', () async {
    FlutterSecureStorage.setMockInitialValues({});

    expect((await store.readOwner(5)).phone, '');
    final saved = await store.writeOwner(
      5,
      const OwnerContact(name: 'Anh Hưng', phone: '0912345678'),
    );

    expect(saved, isTrue);
    final owner = await store.readOwner(5);
    expect(owner.name, 'Anh Hưng');
    expect(owner.phone, '0912345678');
    expect((await store.readOwner(6)).name, '');
  });

  test('dữ liệu chủ nhà hỏng thì coi như chưa lưu', () async {
    FlutterSecureStorage.setMockInitialValues({
      'nt_owner_5': 'không phải json',
    });

    final owner = await store.readOwner(5);
    expect(owner.name, '');
    expect(owner.phone, '');
  });
}
