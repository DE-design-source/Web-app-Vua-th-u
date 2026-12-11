import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/user_model.dart';

class SessionRepository {
  const SessionRepository(this._api);

  final ApiClient _api;

  Future<MeModel> me() async => MeModel.fromJson((await _api.get('/me')).map);

  Future<AppConfigModel> config() async =>
      AppConfigModel.fromJson((await _api.get('/config')).map);

  /// Đổi vai trò của chính tài khoản (cùng SĐT); trả token mới và câu báo của máy chủ.
  Future<({String token, String message})> switchRole(UserRole role) async {
    final data = (await _api.post('/auth/switch-role', {'role': role.api})).map;
    final token = data['access_token'];
    if (token is! String || token.isEmpty) {
      throw const ApiException.badData();
    }
    final message = data['message'];
    return (token: token, message: message is String ? message : '');
  }
}
