import 'package:buildmap/core/utils/province_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TP. Hồ Chí Minh, Hà Nội lên đầu; tỉnh khác giữ thứ tự', () {
    expect(
      featuredProvincesFirst([
        'An Giang',
        'Hà Nội',
        'Đà Nẵng',
        'TP. Hồ Chí Minh',
      ]),
      ['TP. Hồ Chí Minh', 'Hà Nội', 'An Giang', 'Đà Nẵng'],
    );
    expect(featuredProvincesFirst(['An Giang']), ['An Giang']);
  });
}
