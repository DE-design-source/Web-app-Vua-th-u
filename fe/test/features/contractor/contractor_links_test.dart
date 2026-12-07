import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chuẩn hoá SĐT di động Việt Nam cho Zalo', () {
    expect(zaloPhone('0912 345 678'), '0912345678');
    expect(zaloPhone('+84912345678'), '0912345678');
    expect(zaloPhone('091.234.5678'), '0912345678');
    expect(zaloPhone('0212345678'), isNull);
    expect(zaloPhone(''), isNull);
  });

  test('link Zalo theo SĐT, không có SĐT thì mở Zalo', () {
    expect(zaloUri('0912 345 678').toString(), 'https://zalo.me/0912345678');
    expect(zaloUri().toString(), 'https://zalo.me/');
    expect(zaloUri('123').toString(), 'https://zalo.me/');
  });

  test('SĐT 10 số viết tách nhóm', () {
    expect(prettyPhone('0912345678'), '0912 345 678');
    expect(prettyPhone('123'), '123');
  });
}
