import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Bản nhớ trên máy của cấu hình (`/config`) và người dùng (`/me`) lần tải gần nhất,
/// để mở app khi mất mạng vẫn vào được màn chụp.
abstract interface class SessionCacheStore {
  /// null khi chưa có hoặc bản nhớ hỏng.
  Future<Map<String, dynamic>?> read(String name);

  /// [json] null: xoá bản nhớ.
  Future<void> write(String name, Map<String, dynamic>? json);
}

/// Không nhớ gì.
class NoSessionCacheStore implements SessionCacheStore {
  const NoSessionCacheStore();

  @override
  Future<Map<String, dynamic>?> read(String name) async => null;

  @override
  Future<void> write(String name, Map<String, dynamic>? json) async {}
}

/// Giữ trong bộ nhớ (test).
class MemorySessionCacheStore implements SessionCacheStore {
  final Map<String, Map<String, dynamic>> _items = {};

  @override
  Future<Map<String, dynamic>?> read(String name) async => _items[name];

  @override
  Future<void> write(String name, Map<String, dynamic>? json) async {
    if (json == null) {
      _items.remove(name);
    } else {
      _items[name] = json;
    }
  }
}

/// Lưu JSON trong bộ nhớ thường của app (SharedPreferences).
class DeviceSessionCacheStore implements SessionCacheStore {
  const DeviceSessionCacheStore();

  static String _key(String name) => 'session_cache_$name';

  @override
  Future<Map<String, dynamic>?> read(String name) async {
    final raw = (await SharedPreferences.getInstance()).getString(_key(name));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(String name, Map<String, dynamic>? json) async {
    final prefs = await SharedPreferences.getInstance();
    if (json == null) {
      await prefs.remove(_key(name));
    } else {
      await prefs.setString(_key(name), jsonEncode(json));
    }
  }
}
