import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_logo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  late FakeContractorRepository repo;
  late ContractorLogoController controller;

  setUp(() {
    repo = FakeContractorRepository();
    controller = ContractorLogoController(repo);
  });

  tearDown(() => controller.dispose());

  test('chưa có logo: lấy cỡ, nhãn từ hồ sơ, không tải ảnh logo', () async {
    await controller.load();

    expect(repo.calls, ['home']);
    expect(controller.company, 'Công ty TNHH Xây dựng Hùng Phát');
    expect(controller.size, 2);
    expect(controller.sizeLabel, 'Vừa');
    expect(controller.badge, isTrue);
    expect(controller.logo, isNull);
  });

  test('đã có logo thì tải ảnh logo', () async {
    final json = ntHomeJson()..['profile'] = ntProfileJson(hasLogo: true);
    repo
      ..homeData = NtHome.fromJson(json)
      ..logoData = Uint8List.fromList([1, 2, 3]);

    await controller.load();

    expect(repo.calls, ['home', 'logoBytes']);
    expect(controller.logo, [1, 2, 3]);
    expect(controller.hasLogo, isTrue);
  });

  test('tải logo lên rồi bỏ logo', () async {
    await controller.load();
    final file = UploadFile(name: 'logo.png', bytes: Uint8List.fromList([9]));

    final up = await controller.uploadLogo(file);
    expect(up.message, 'Đã tải logo lên.');
    expect(controller.hasLogo, isTrue);
    expect(controller.logo, [9]);

    final down = await controller.deleteLogo();
    expect(down.message, 'Đã bỏ logo.');
    expect(controller.hasLogo, isFalse);
    expect(controller.logo, isNull);
  });

  test('lưu tên thương hiệu, cỡ và nhãn', () async {
    await controller.load();
    controller
      ..setSize(3)
      ..setBadge(false);

    final result = await controller.save('  Hùng Phát  ');

    expect(result.ok, isTrue);
    expect(result.message, 'Đã lưu logo trên ảnh.');
    expect(repo.calls.last, 'saveBranding Hùng Phát 3 false');
    expect(controller.sizeLabel, 'Lớn');
  });

  test('lưu lỗi trả câu báo', () async {
    repo.nextError = const ApiException('Tên thương hiệu tối đa 20 ký tự');

    final result = await controller.save('A');

    expect(result.ok, isFalse);
    expect(result.message, 'Tên thương hiệu tối đa 20 ký tự');
    expect(controller.isSaving, isFalse);
  });

  test('máy chủ không gửi câu báo thì báo "Đã lưu."', () async {
    repo.brandingMessage = '';
    await controller.load();

    final result = await controller.save('A');

    expect(result.message, 'Đã lưu.');
  });
}
