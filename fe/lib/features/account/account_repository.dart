import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/session/user_model.dart';

abstract interface class AccountRepository {
  Future<MeModel> saveBank({
    required String name,
    required String number,
    required String owner,
  });

  /// Trả câu báo của máy chủ; rỗng khi máy chủ không gửi.
  Future<String> deleteAccount();
}

class ApiAccountRepository implements AccountRepository {
  const ApiAccountRepository(this._api);

  final ApiClient _api;

  @override
  Future<MeModel> saveBank({
    required String name,
    required String number,
    required String owner,
  }) async {
    await _api.put('/me/bank', {
      'bank_name': name,
      'bank_no': number,
      'bank_owner': owner,
    });
    return MeModel.fromJson((await _api.get('/me')).map);
  }

  @override
  Future<String> deleteAccount() async =>
      switch ((await _api.delete('/me')).data) {
        {'message': final String message} => message,
        _ => '',
      };
}
