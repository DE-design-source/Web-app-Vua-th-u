import 'package:buildmap/features/account/account_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

void main() {
  test('xoá tài khoản: trả câu báo của máy chủ', () async {
    final server = FakeServer()
      ..on('DELETE /me', {'message': 'Đã xoá tài khoản của bạn.'});
    final repository = ApiAccountRepository(server.client());
    expect(await repository.deleteAccount(), 'Đã xoá tài khoản của bạn.');
  });

  test('máy chủ không gửi câu báo: trả rỗng', () async {
    final server = FakeServer()..on('DELETE /me', null);
    final repository = ApiAccountRepository(server.client());
    expect(await repository.deleteAccount(), isEmpty);
  });
}
