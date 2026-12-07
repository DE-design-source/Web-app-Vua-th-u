import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/user_model.dart';

class SessionRepository {
  const SessionRepository(this._api);

  final ApiClient _api;

  Future<MeModel> me() async => MeModel.fromJson((await _api.get('/me')).map);

  Future<AppConfigModel> config() async =>
      AppConfigModel.fromJson((await _api.get('/config')).map);
}
