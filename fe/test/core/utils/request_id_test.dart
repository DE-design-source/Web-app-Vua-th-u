import 'package:buildmap/core/utils/request_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mã yêu cầu 32 ký tự hex, mỗi lần một mã', () {
    final a = newRequestId();
    expect(a, matches(RegExp(r'^[0-9a-f]{32}$')));
    expect(newRequestId(), isNot(a));
  });
}
