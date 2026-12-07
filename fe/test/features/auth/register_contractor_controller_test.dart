import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/register_contractor_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_repository.dart';

Future<bool> _submit(
  RegisterContractorController controller, {
  String name = 'Nguyễn Văn A',
  String phone = '0912 345 678',
  String company = 'Công ty B',
}) => controller.submit(
  name: name,
  phone: phone,
  company: company,
  street: ' 12 Lê Lợi ',
);

void main() {
  test('thiếu họ tên, SĐT sai, thiếu tên công ty: báo dưới từng ô', () async {
    final repo = FakeAuthRepository();
    final controller = RegisterContractorController(repo);
    addTearDown(controller.dispose);
    final done = await _submit(controller, name: ' ', phone: '12', company: '');
    expect(done, isFalse);
    expect(controller.fields.keys, ['name', 'phone', 'company']);
    expect(controller.fields['company'], 'Nhập tên công ty.');
    expect(repo.calls, isEmpty);
  });

  test('gửi đủ: chuẩn hoá SĐT, giữ hạng mục và địa chỉ đã chọn', () async {
    final repo = FakeAuthRepository();
    final controller = RegisterContractorController(repo);
    addTearDown(controller.dispose);
    await controller.loadDivisions();
    controller
      ..setProvince('Đà Nẵng')
      ..setWard('Hải Châu')
      ..toggleCategory('Nội thất')
      ..toggleCategory('Nhà phố')
      ..toggleCategory('Căn hộ')
      ..toggleCategory('Căn hộ');
    expect(await _submit(controller), isTrue);
    final input = repo.contractorInput;
    expect(input?.phone, '0912345678');
    expect(input?.categories, ['Nhà phố', 'Nội thất']);
    expect(input?.province, 'Đà Nẵng');
    expect(input?.ward, 'Hải Châu');
    expect(input?.street, '12 Lê Lợi');
    expect(controller.sent, contains('Vua Thầu xác minh xong'));
  });

  test('đổi tỉnh: bỏ phường đã chọn, danh sách phường theo tỉnh mới', () async {
    final controller = RegisterContractorController(FakeAuthRepository());
    addTearDown(controller.dispose);
    await controller.loadDivisions();
    expect(controller.provinceNames, ['Đà Nẵng', 'TP. Hồ Chí Minh']);
    controller
      ..setProvince('Đà Nẵng')
      ..setWard('Thanh Khê')
      ..setProvince('TP. Hồ Chí Minh');
    expect(controller.ward, '');
    expect(controller.wardNames, ['Bến Thành', 'Sài Gòn']);
  });

  test('tải tỉnh lỗi: báo lỗi, tải lại được', () async {
    final repo = FakeAuthRepository(
      divisionError: const ApiException.network(),
    );
    final controller = RegisterContractorController(repo);
    addTearDown(controller.dispose);
    await controller.loadDivisions();
    expect(controller.divisionError, isNotEmpty);
    repo.divisionError = null;
    await controller.loadDivisions();
    expect(controller.divisionError, isEmpty);
    expect(controller.divisions, fakeDivisions);
  });

  test('máy chủ báo SĐT đã có tài khoản: hiện câu báo, chưa gửi xong', () async {
    final controller = RegisterContractorController(
      FakeAuthRepository(
        registerError: const ApiException(
          'Số 0912345678 đã có tài khoản. Quay lại, nhập số này để đăng nhập.',
          status: 409,
        ),
      ),
    );
    addTearDown(controller.dispose);
    expect(await _submit(controller), isFalse);
    expect(controller.error, contains('đã có tài khoản'));
    expect(controller.sent, isEmpty);
    expect(controller.busy, isFalse);
  });

  test('chọn hạng mục: tính là đã nhập, bỏ chọn hết thì không', () {
    final controller = RegisterContractorController(FakeAuthRepository());
    addTearDown(controller.dispose);
    contractorCategories.forEach(controller.toggleCategory);
    expect(controller.categories, contractorCategories);
    expect(controller.hasPicks, isTrue);
    contractorCategories.forEach(controller.toggleCategory);
    expect(controller.hasPicks, isFalse);
  });
}
