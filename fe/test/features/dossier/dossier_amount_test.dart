import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/dossier_amount.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/house_json.dart';

/// Tiền hiện trên trang hồ sơ, giống web: hồ sơ bị từ chối không trả tiền.
DossierDetailModel _detail(
  String status, {
  int amount = 35000,
  int pay = 40000,
}) {
  final json = detailJson(status: status);
  (json['house']! as Map<String, Object?>)['amount'] = amount;
  json['pay'] = pay;
  return DossierDetailModel.fromJson(json);
}

void main() {
  test('nháp và trả lại: tiền tính theo ảnh đạt', () {
    expect(_detail('nhap').shownAmount, 40000);
    expect(_detail('tra_lai').shownAmount, 40000);
  });

  test('đã gửi: tiền của hồ sơ (có thể đã sửa tay)', () {
    expect(_detail('cho_duyet').shownAmount, 35000);
    expect(_detail('da_duyet', amount: 20000).shownAmount, 20000);
    expect(_detail('da_chi').shownAmount, 35000);
  });

  test('bị từ chối: 0đ', () {
    expect(_detail('tu_choi').shownAmount, 0);
  });
}
