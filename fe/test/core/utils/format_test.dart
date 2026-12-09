import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tiền, ngày giờ Việt Nam, khoảng cách', () {
    expect(formatMoney(1250000), '1.250.000đ');
    expect(formatMoney(-20000), '-20.000đ');
    expect(
      formatDateTime(DateTime.utc(2026, 12, 1, 18, 5)),
      '01:05 02/12/2026',
    );
    expect(formatDistance(344), '340 m');
    expect(formatDistance(1240), '1,2 km');
    expect(distanceMeters(16, 108, 16, 108), 0);
    expect(distanceMeters(16, 108, 16.001, 108), closeTo(111, 1));
  });

  test('số thập phân, dung lượng dùng dấu phẩy', () {
    expect(formatDecimal(4.5), '4,5');
    expect(formatDecimal(4.84), '4,8');
    expect(formatDecimal(2.456, digits: 2), '2,46');
    expect(formatMegabytes(1572864), '1,5 MB');
    expect(formatMegabytes(12 * 1024 * 1024), '12 MB');
    expect(formatDistance(2400), '2,4 km');
    expect(formatDistance(35), '40 m');
  });

  test('số điện thoại', () {
    expect(normalizePhone('+84 901.234-567'), '0901234567');
    expect(normalizePhone('84901234567'), '0901234567');
    expect(validatePhone('0901234567'), isNull);
    expect(validatePhone('12345'), isNotNull);
    expect(validateBankNumber('0123 456 789'), isNull);
    expect(validateBankNumber('12a'), isNotNull);
  });

  test('bao lâu trước theo ngày giờ Việt Nam', () {
    final now = DateTime.utc(2026, 12, 9, 3);
    expect(formatDaysAgo(DateTime.utc(2026, 12, 8, 18), now), 'Hôm nay');
    expect(formatDaysAgo(DateTime.utc(2026, 12, 8, 16), now), 'Hôm qua');
    expect(formatDaysAgo(DateTime.utc(2026, 12, 2, 3), now), '7 ngày trước');
    expect(formatDaysAgo(DateTime.utc(2026, 10, 1), now), '2 tháng trước');
    expect(formatDaysAgo(DateTime.utc(2025, 11, 1), now), '1 năm trước');
    expect(formatDaysAgo(DateTime.utc(2026, 12, 10), now), 'Hôm nay');
  });
}
