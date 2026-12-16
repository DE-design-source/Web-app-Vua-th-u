import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/storage/session_cache_store.dart';

class SessionRepository {
  const SessionRepository(
    this._api, {
    this._cache = const NoSessionCacheStore(),
  });

  final ApiClient _api;
  final SessionCacheStore _cache;

  static const String _meKey = 'me';
  static const String _configKey = 'config';

  Future<MeModel> me() async {
    final json = (await _api.get('/me')).map;
    final me = MeModel.fromJson(json);
    await _remember(_meKey, _withoutBankNumber(json));
    return me;
  }

  /// Bản nhớ trên máy (localStorage trên web) không giữ số tài khoản đầy đủ: chỉ 4 số cuối như app hiển thị.
  static Map<String, dynamic> _withoutBankNumber(Map<String, dynamic> json) {
    final bank = json['bank'];
    if (bank is! Map<String, dynamic>) return json;
    final no = bank['no'];
    if (no is! String || no.length <= 4) return json;
    return {
      ...json,
      'bank': {...bank, 'no': no.substring(no.length - 4)},
    };
  }

  Future<AppConfigModel> config() async {
    final json = (await _api.get('/config')).map;
    final config = AppConfigModel.fromJson(json);
    await _remember(_configKey, json);
    return config;
  }

  /// Cấu hình lần tải gần nhất trên máy; null khi chưa có hoặc hỏng.
  Future<AppConfigModel?> savedConfig() =>
      _saved(_configKey, AppConfigModel.fromJson);

  /// Người dùng lần tải gần nhất trên máy; null khi chưa có, đã đăng xuất hoặc hỏng.
  Future<MeModel?> savedMe() => _saved(_meKey, MeModel.fromJson);

  /// Đăng xuất: quên người dùng đã nhớ.
  Future<void> forgetMe() async {
    try {
      await _cache.write(_meKey, null);
    } on Exception {
      // Không xoá được thì bản nhớ vẫn vô dụng: mở app ngoại tuyến cần token, token đã xoá.
      return;
    }
  }

  Future<void> _remember(String name, Map<String, dynamic> json) async {
    try {
      await _cache.write(name, json);
    } on Exception {
      // Bản nhớ chỉ dùng khi mất mạng; ghi lỗi thì lần mở ngoại tuyến hiện màn lỗi như cũ.
      return;
    }
  }

  Future<T?> _saved<T>(
    String name,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    try {
      final json = await _cache.read(name);
      return json == null ? null : parse(json);
    } on Exception {
      return null;
    }
  }
}
