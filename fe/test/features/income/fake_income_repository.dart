import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/income/income_model.dart';
import 'package:buildmap/features/income/income_repository.dart';

import '../../support/fakes.dart';

Map<String, Object?> incomeJson({
  Map<String, Object?>? bank,
  List<Object> payouts = const [],
}) => {
  'money': {...moneyJson, 'paid': 0},
  'bank': bank ?? emptyBankJson,
  'user_bank': '',
  'pays': payouts,
  'adjustments': <Object>[],
};

class FakeIncomeRepository implements IncomeRepository {
  FakeIncomeRepository(this.json);

  Map<String, Object?> json;
  int loads = 0;

  /// Số lần tải tiếp theo sẽ báo lỗi mạng.
  int failures = 0;

  @override
  Future<IncomeModel> income() async {
    loads++;
    if (failures > 0) {
      failures--;
      throw const ApiException.network();
    }
    return IncomeModel.fromJson(json);
  }

  @override
  Future<PayoutDetailModel> payout(int id) async => PayoutDetailModel.fromJson({
    'batch': {
      ...payoutJson(id: id),
      'status': 'da_chi',
      'has_receipt': false,
      'receipt_version': '',
      'ctv_id': 7,
      'ctv_name': 'Nguyễn Văn A',
      'ctv_phone': '',
      'ctv_bank': '',
      'by_name': 'Kế toán',
    },
    'rows': <Object>[],
    'adjustments': <Object>[],
    'logs': <Object>[],
    'total': payoutTotal,
  });

  /// `total` ngoài cùng: máy chủ tính lại cho riêng CTV (phiếu gộp nhiều người).
  int payoutTotal = 210000;
}
