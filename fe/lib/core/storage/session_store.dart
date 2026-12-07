import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lưu phiên trên máy: token trong kho bảo mật; SĐT và vai trò đăng nhập gần nhất trong bộ nhớ thường.
abstract interface class SessionStore {
  Future<String?> readToken();
  Future<void> writeToken(String? token);
  Future<String> readLastPhone();
  Future<void> writeLastPhone(String phone);

  /// Vai trò chọn lần trước ("ctv" | "nhathau"); rỗng khi chưa chọn.
  Future<String> readRole();
  Future<void> writeRole(String role);
}

class DeviceSessionStore implements SessionStore {
  const DeviceSessionStore();

  static const FlutterSecureStorage _secure = FlutterSecureStorage();
  static const String _tokenKey = 'access_token';
  static const String _phoneKey = 'last_phone';
  static const String _roleKey = 'last_role';

  /// Khóa token của app cũ cùng địa chỉ /app/: đọc một lần rồi chuyển sang [_tokenKey].
  static const String _legacyTokenKey = 'token';

  @override
  Future<String?> readToken() async {
    final token = await _secure.read(key: _tokenKey);
    if (token != null && token.isNotEmpty) return token;
    final legacy = await _secure.read(key: _legacyTokenKey);
    if (legacy == null || legacy.isEmpty) return null;
    await _secure.write(key: _tokenKey, value: legacy);
    await _secure.delete(key: _legacyTokenKey);
    return legacy;
  }

  @override
  Future<void> writeToken(String? token) async {
    if (token != null) {
      await _secure.write(key: _tokenKey, value: token);
      return;
    }
    await _secure.delete(key: _tokenKey);
    await _secure.delete(key: _legacyTokenKey);
  }

  @override
  Future<String> readLastPhone() async =>
      (await SharedPreferences.getInstance()).getString(_phoneKey) ?? '';

  @override
  Future<void> writeLastPhone(String phone) async =>
      (await SharedPreferences.getInstance()).setString(_phoneKey, phone);

  @override
  Future<String> readRole() async =>
      (await SharedPreferences.getInstance()).getString(_roleKey) ?? '';

  @override
  Future<void> writeRole(String role) async =>
      (await SharedPreferences.getInstance()).setString(_roleKey, role);
}
