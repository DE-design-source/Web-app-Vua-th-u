import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('link nhà thầu có SĐT: chọn sẵn vai trò và tự đăng nhập', () {
    final link = LoginLinkModel.fromQuery({
      'as': 'nhathau',
      'phone': ' 0912 345 678 ',
    });
    expect(link?.role, UserRole.nhathau);
    expect(link?.phone, '0912345678');
    expect(link?.autoSubmit, isTrue);
  });

  test('link CTV không có SĐT: chỉ chọn sẵn vai trò', () {
    final link = LoginLinkModel.fromQuery({'as': 'ctv'});
    expect(link?.role, UserRole.ctv);
    expect(link?.autoSubmit, isFalse);
  });

  test('vai trò lạ hoặc không có as: bỏ qua link', () {
    expect(LoginLinkModel.fromQuery({'as': 'admin', 'phone': '09'}), isNull);
    expect(LoginLinkModel.fromQuery({'phone': '0912345678'}), isNull);
  });
}
