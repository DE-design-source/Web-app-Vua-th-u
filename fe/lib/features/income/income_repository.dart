import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/features/income/income_model.dart';

abstract interface class IncomeRepository {
  Future<IncomeModel> income();
  Future<PayoutDetailModel> payout(int id);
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
}
