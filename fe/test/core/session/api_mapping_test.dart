import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('đổi mã trạng thái, mục lọc, ô của máy chủ', () {
    expect(statusFromApi('nhap'), 'draft');
    expect(statusFromApi('tra_lai'), 'returned');
    expect(statusFromApi('da_chi'), 'paid');
    expect(tabFromApi('can_lam'), 'todo');
    expect(tabToApi('todo'), 'can_lam');
    expect(tabToApi(''), '');
    expect(fieldFromApi('contractor_phone'), 'contractorPhone');
    expect(dossierCode(12), 'HS-00012');
  });

  test('giờ Việt Nam của máy chủ đổi qua lại UTC', () {
    expect(
      parseVietnamMinute('2026-12-01 09:00'),
      DateTime.utc(2026, 12, 1, 2),
    );
    expect(parseVietnamMinute(''), isNull);
    expect(
      formatVietnamMinute(DateTime.utc(2026, 12, 1, 2)),
      '2026-12-01 09:00',
    );
    expect(parseVietnamDate('01/12/2026'), DateTime.utc(2026, 11, 30, 17));
    expect(parseVietnamDate('2026-12-01'), isNull);
  });

  test('cấu hình: giá lấy từ bảng pay, nhãn trạng thái cho CTV', () {
    final config = AppConfigModel.fromJson(configJson);
    expect(config.priceMin, 35000);
    expect(config.priceMore, 50000);
    expect(config.status('draft').label, 'Chưa gửi');
    expect(config.status('returned').tone, 'warn');
  });

  test('cấu hình: máy chủ còn gửi video_bonus thì vẫn đọc được, bỏ qua (29/12/2026)', () {
    expect(configJson['video_bonus'], isNotNull);
    final config = AppConfigModel.fromJson({...configJson, 'video_bonus': 'x'});
    expect(config.minPhotos, AppConfigModel.fromJson(configJson).minPhotos);
    expect(config.priceMin, 35000);
  });

  test('tài khoản ngân hàng: rỗng là chưa có, số chỉ giữ 4 số cuối', () {
    expect(BankModel.fromJsonOrNull(emptyBankJson), isNull);
    final bank = BankModel.fromJsonOrNull({
      'name': 'ACB',
      'no': '0123456789',
      'owner': 'NGUYEN A',
    });
    expect(bank?.number, '****6789');
    final me = MeModel.fromJson(meJson);
    expect(me.user.phone, '0900000001');
    expect(me.bank, isNull);
  });
}
