import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/json_reader.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/division_model.dart';

abstract interface class AuthRepository {
  /// [as]: vai trò chọn ở màn đăng nhập; máy chủ trả 409 khi SĐT thuộc vai trò khác.
  Future<PhoneResultModel> phone(String phone, {required UserRole as});
  Future<AuthSessionModel> register(RegisterInput input);

  /// Gửi đăng ký nhà thầu; máy chủ tạo tài khoản và trả phiên đăng nhập.
  Future<ContractorRegisterResult> registerContractor(
    ContractorRegisterInput input,
  );

  /// 34 tỉnh / thành kèm phường / xã.
  Future<List<DivisionModel>> divisions();
}

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<PhoneResultModel> phone(String phone, {required UserRole as}) async =>
      PhoneResultModel.fromJson(
        (await _api.post('/auth/phone', {'phone': phone, 'as': as.api})).map,
      );

  @override
  Future<AuthSessionModel> register(RegisterInput input) async =>
      AuthSessionModel.fromJson(
        (await _api.post('/auth/register', input.toJson())).map,
      );

  @override
  Future<ContractorRegisterResult> registerContractor(
    ContractorRegisterInput input,
  ) async => ContractorRegisterResult.fromJson(
    (await _api.post('/auth/register-nt', input.toJson())).map,
  );

  @override
  Future<List<DivisionModel>> divisions() async {
    final data = await _api.getJson('/geo/divisions');
    if (data is! List) throw const ApiException.badData();
    return [for (final d in data.whereType<Json>()) DivisionModel.fromJson(d)];
  }
}
