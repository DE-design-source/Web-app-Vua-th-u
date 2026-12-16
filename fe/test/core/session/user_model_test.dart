import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('đọc vai trò của tài khoản', () {
    expect(UserRole.fromApi('ctv'), UserRole.ctv);
    expect(UserRole.fromApi('nhathau'), UserRole.nhathau);
    expect(UserRole.fromApi('admin'), UserRole.other);
    expect(UserRole.nhathau.api, 'nhathau');
  });

  test('CTV: có tiền, không phải nhà thầu', () {
    final me = MeModel.fromJson(meJson);
    expect(me.user.role, UserRole.ctv);
    expect(me.user.isContractor, isFalse);
    expect(me.money.paid, 350000);
  });

  test('nhà thầu: máy chủ không gửi money vẫn đọc được', () {
    final me = MeModel.fromJson({
      'user': {
        'id': 9,
        'username': '0900000009',
        'name': 'Công ty B',
        'role': 'nhathau',
      },
      'bank': emptyBankJson,
      'todo': 0,
    });
    expect(me.user.isContractor, isTrue);
    expect(me.money.paid, 0);
    expect(me.bank, isNull);
  });

  test('cờ thẩm định viên: chỉ CTV, thiếu thì false', () {
    const base = {'id': 1, 'username': '0900000001', 'name': 'A'};
    expect(UserModel.fromJson(base).canAppraise, isFalse);
    final appraiser = UserModel.fromJson({...base, 'appraiser': true});
    expect(appraiser.isAppraiser, isTrue);
    expect(appraiser.canAppraise, isTrue);
    expect(
      UserModel.fromJson({...base, 'role': 'nhathau', 'appraiser': true})
          .canAppraise,
      isFalse,
    );
    expect(MeModel.fromJson(meJson).user.canAppraise, isFalse);
  });

  test('thiếu role coi là CTV', () {
    final user = UserModel.fromJson({
      'id': 1,
      'username': '0900000001',
      'name': 'A',
    });
    expect(user.role, UserRole.ctv);
  });

  test('cấu hình có link form đăng ký nhà thầu', () {
    expect(
      AppConfigModel.fromJson({
        ...configJson,
        'nt_form': 'https://form.example/nt',
      }).ntForm,
      'https://form.example/nt',
    );
    final missing = Map<String, Object?>.of(configJson)..remove('nt_form');
    expect(AppConfigModel.fromJson(missing).ntForm, '');
  });
}
