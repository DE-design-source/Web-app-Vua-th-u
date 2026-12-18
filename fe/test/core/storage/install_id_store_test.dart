import 'dart:math' as math;

import 'package:buildmap/core/storage/install_id_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _uuidV4 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

void main() {
  test('mã mới đúng dạng UUID v4 chữ thường 36 ký tự', () {
    final random = math.Random(1);
    for (var i = 0; i < 200; i++) {
      final id = newInstallId(random);
      expect(id, hasLength(36));
      expect(id, matches(_uuidV4));
    }
    expect(newInstallId(), matches(_uuidV4));
  });

  test('trên máy: sinh một lần, các lần đọc sau giữ nguyên', () async {
    SharedPreferences.setMockInitialValues({});
    const store = DeviceInstallIdStore();
    final first = await store.readInstallId();
    expect(first, matches(_uuidV4));
    expect(await store.readInstallId(), first);
    expect(await const DeviceInstallIdStore().readInstallId(), first);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('install_id'), first);
  });

  test('trên máy: đọc mã đã lưu từ trước', () async {
    const saved = '3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b';
    SharedPreferences.setMockInitialValues({'install_id': saved});
    expect(await const DeviceInstallIdStore().readInstallId(), saved);
  });

  test('trên máy: số giây chưa gửi mặc định 0, ghi rồi đọc lại', () async {
    SharedPreferences.setMockInitialValues({});
    const store = DeviceInstallIdStore();
    expect(await store.readUnsentSeconds(), 0);
    await store.writeUnsentSeconds(42);
    expect(await store.readUnsentSeconds(), 42);
  });

  test('trong bộ nhớ: mã ổn định giữa các lần đọc', () async {
    final store = MemoryInstallIdStore();
    final first = await store.readInstallId();
    expect(first, matches(_uuidV4));
    expect(await store.readInstallId(), first);
  });
}
