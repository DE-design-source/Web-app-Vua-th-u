import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

/// Mã riêng của lần cài app trên máy này (UUID v4) và số giây dùng app chưa báo được về máy chủ.
abstract interface class InstallIdStore {
  /// Chưa có thì sinh mới và lưu lại; các lần sau trả đúng mã đó tới khi gỡ app.
  Future<String> readInstallId();

  Future<int> readUnsentSeconds();
  Future<void> writeUnsentSeconds(int seconds);
}

/// UUID v4 chữ thường 36 ký tự, ví dụ `3f2b8c1e-9a4d-4e7f-8b21-0c5d6e7f8a9b`.
String newInstallId([math.Random? random]) {
  final r = random ?? math.Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) r.nextInt(256)];
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class DeviceInstallIdStore implements InstallIdStore {
  const DeviceInstallIdStore();

  static const String _idKey = 'install_id';
  static const String _unsentKey = 'app_usage_unsent_seconds';

  @override
  Future<String> readInstallId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_idKey);
    if (saved != null && saved.length == 36) return saved;
    final id = newInstallId();
    await prefs.setString(_idKey, id);
    return id;
  }

  @override
  Future<int> readUnsentSeconds() async =>
      (await SharedPreferences.getInstance()).getInt(_unsentKey) ?? 0;

  @override
  Future<void> writeUnsentSeconds(int seconds) async =>
      (await SharedPreferences.getInstance()).setInt(_unsentKey, seconds);
}

/// Giữ trong bộ nhớ (test, hoặc khi không muốn ghi xuống máy).
class MemoryInstallIdStore implements InstallIdStore {
  MemoryInstallIdStore({String? installId, this._random}) : _id = installId;

  String? _id;
  final math.Random? _random;
  int unsentSeconds = 0;

  @override
  Future<String> readInstallId() async => _id ??= newInstallId(_random);

  @override
  Future<int> readUnsentSeconds() async => unsentSeconds;

  @override
  Future<void> writeUnsentSeconds(int seconds) async => unsentSeconds = seconds;
}
