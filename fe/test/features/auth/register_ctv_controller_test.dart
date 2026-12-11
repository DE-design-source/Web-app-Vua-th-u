import 'package:buildmap/features/auth/register_ctv_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';

void main() {
  test(
    'Cá nhân: gửi vai trò ctv, tỉnh, phường, số nhà; không gửi công ty',
    () async {
      final picks = RegisterCtvController(FakeAuthRepository());
      await picks.loadDivisions();
      picks
        ..toggleCategory('Căn hộ')
        ..setProvince('Đà Nẵng')
        ..setWard('Hải Châu');
      expect(picks.wardNames, ['Hải Châu', 'Thanh Khê']);
      final json = picks
          .input(
            name: ' An ',
            phone: '0912345678',
            company: 'X',
            street: ' 5 Lê Lợi ',
          )
          .toJson();
      expect(json, {
        'name': 'An',
        'phone': '0912345678',
        'province': 'Đà Nẵng',
        'ward': 'Hải Châu',
        'street': '5 Lê Lợi',
        'role': 'ctv',
      });
    },
  );

  test('Tổ đội: vai trò todoi, tên tổ đội, hạng mục theo thứ tự; đổi tỉnh thì bỏ phường', () {
    final picks = RegisterCtvController(FakeAuthRepository())
      ..setTeam(true)
      ..toggleCategory('Nội thất')
      ..toggleCategory('Nhà phố')
      ..toggleCategory('Căn hộ')
      ..toggleCategory('Căn hộ')
      ..setProvince('Đà Nẵng')
      ..setWard('Hải Châu')
      ..setProvince('TP. Hồ Chí Minh');
    expect(picks.ward, '');
    final json = picks
        .input(name: 'An', phone: '0912345678', company: ' Tổ A ', street: '')
        .toJson();
    expect(json['role'], 'todoi');
    expect(json['company'], 'Tổ A');
    expect(json['categories'], ['Nhà phố', 'Nội thất']);
  });
}
