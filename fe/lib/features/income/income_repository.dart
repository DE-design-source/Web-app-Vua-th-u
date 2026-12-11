import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/income/income_model.dart';

abstract interface class IncomeRepository {
  Future<IncomeModel> income();
  Future<PayoutDetailModel> payout(int id);

  /// Ảnh biên lai (`GET /batches/{id}/receipt`, cần token); [version] để tải lại khi đổi ảnh.
  String receiptUrl(int id, String version);

  /// Ảnh bìa nhỏ của hồ sơ.
  String photoUrl(int photoId);
  Map<String, String> get photoHeaders;
}

class ApiIncomeRepository implements IncomeRepository {
  const ApiIncomeRepository(this._api);

  final ApiClient _api;

  @override
  Future<IncomeModel> income() async =>
      IncomeModel.fromJson((await _api.get('/ctv/income')).map);

  @override
  Future<PayoutDetailModel> payout(int id) async =>
      PayoutDetailModel.fromJson((await _api.get('/batches/$id')).map);

  @override
  String receiptUrl(int id, String version) =>
      _api.uri('/batches/$id/receipt', {'v': version}).toString();

  @override
  String photoUrl(int photoId) =>
      _api.uri('/photos/$photoId', {'size': 'card'}).toString();

  @override
  Map<String, String> get photoHeaders => _api.authHeaders;
}
