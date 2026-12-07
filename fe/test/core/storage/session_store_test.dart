import 'package:buildmap/core/storage/session_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const store = DeviceSessionStore();
  const secure = FlutterSecureStorage();

  test('ghi rồi đọc lại token', () async {
    FlutterSecureStorage.setMockInitialValues({});

    expect(await store.readToken(), isNull);
    await store.writeToken('abc');
    expect(await store.readToken(), 'abc');
  });

  test('token của app cũ được chuyển sang khóa mới', () async {
    FlutterSecureStorage.setMockInitialValues({'token': 'cu'});

    expect(await store.readToken(), 'cu');
    expect(await secure.read(key: 'access_token'), 'cu');
    expect(await secure.read(key: 'token'), isNull);
    expect(await store.readToken(), 'cu');
  });

  test('có token mới thì bỏ qua token cũ', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'moi',
      'token': 'cu',
    });

    expect(await store.readToken(), 'moi');
  });

  test('token mới rỗng thì lấy token cũ', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': '',
      'token': 'cu',
    });

    expect(await store.readToken(), 'cu');
    expect(await secure.read(key: 'access_token'), 'cu');
  });

  test('đăng xuất xóa cả token cũ để không bị khôi phục lại', () async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'moi',
      'token': 'cu',
    });

    await store.writeToken(null);

    expect(await store.readToken(), isNull);
    expect(await secure.read(key: 'token'), isNull);
  });

  test('SĐT và vai trò gần nhất đọc lại được', () async {
    SharedPreferences.setMockInitialValues({});

    expect(await store.readLastPhone(), '');
    expect(await store.readRole(), '');
    await store.writeLastPhone('0912345678');
    await store.writeRole('nhathau');
    expect(await store.readLastPhone(), '0912345678');
    expect(await store.readRole(), 'nhathau');
  });
}
