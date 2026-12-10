import 'package:buildmap/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('withVietnamCode', () {
    test('số không có mã nước: thêm +84', () {
      expect(withVietnamCode('912 345 678'), '+84912 345 678');
      expect(normalizePhone(withVietnamCode('912345678')), '0912345678');
    });

    test('đã gõ 0 hoặc +84: giữ nguyên', () {
      expect(withVietnamCode('0912345678'), '0912345678');
      expect(withVietnamCode('+84912345678'), '+84912345678');
      expect(withVietnamCode('  '), '');
    });

    test('gõ 84 kèm 9 số (11 số): coi là đã có mã nước', () {
      expect(withVietnamCode('84912345678'), '84912345678');
      expect(withVietnamCode('84 912 345 678'), '84 912 345 678');
      final phone = withVietnamCode('84912345678');
      expect(normalizePhone(phone), '0912345678');
      expect(validatePhone(phone), isNull);
    });

    test('số 84… chưa đủ 11 số vẫn là số trong nước', () {
      expect(withVietnamCode('849123456'), '+84849123456');
    });
  });
}
