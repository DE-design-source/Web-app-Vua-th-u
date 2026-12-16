import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';

void main() {
  late FakeContractorRepository repo;
  late FakeContractorSettingsStore settings;
  late ContractorAccountController controller;

  setUp(() {
    repo = FakeContractorRepository();
    settings = FakeContractorSettingsStore()..grid = true;
    controller = ContractorAccountController(repo, settings);
  });

  tearDown(() => controller.dispose());

  test('tải trang chủ và cài đặt lưới camera', () async {
    await controller.load();

    expect(repo.calls, ['home']);
    expect(controller.displayName, 'Công ty TNHH Xây dựng Hùng Phát');
    expect(controller.cameraGrid, isTrue);
    expect(controller.error, '');
  });

  test('chưa có tên công ty, tên chỉ là SĐT: ẩn như trang chủ', () async {
    final json = ntHomeJson()..['profile'] = ntProfileJson(company: '');
    if (json['user'] case final Map<String, Object?> user) {
      user['name'] = '0905000111';
    }
    repo.homeData = NtHome.fromJson(json);

    await controller.load();

    expect(controller.displayName, '');
    expect(controller.displayName, repo.homeData.displayName);
  });

  test('tải lỗi thì giữ câu báo', () async {
    repo.nextError = const ApiException('Mất mạng');

    await controller.load();

    expect(controller.home, isNull);
    expect(controller.error, 'Mất mạng');
  });

  test('lưu hồ sơ công ty gửi số năm dạng số', () async {
    await controller.load();

    final result = await controller.saveProfile(
      company: '  Hùng Phát  ',
      specialties: const ['Nhà phố'],
      regions: 'Đà Nẵng',
      years: '12',
    );

    expect(result.ok, isTrue);
    expect(result.message, 'Đã lưu hồ sơ công ty.');
    expect(repo.calls.last, 'saveProfile Hùng Phát');
  });

  test('số năm không phải số thì không gửi', () async {
    final result = await controller.saveProfile(
      company: 'A',
      specialties: const [],
      regions: '',
      years: 'mười',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'Số năm kinh nghiệm là số, ví dụ 10.');
    expect(repo.calls, isEmpty);
  });

  test('lưu hồ sơ lỗi trả câu báo của máy chủ', () async {
    repo.nextError = const ApiException('Tên công ty quá dài');

    final result = await controller.saveProfile(
      company: 'A',
      specialties: const [],
      regions: '',
      years: '',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'Tên công ty quá dài');
    expect(controller.isSaving, isFalse);
  });

  test('link hồ sơ năng lực và lời giới thiệu', () async {
    await controller.load();

    final url = await controller.portfolioUrl();

    expect(url, 'http://test/nt/9-abc');
    expect(
      controller.portfolioText('http://test/nt/9-abc'),
      'Hồ sơ năng lực Công Ty TNHH Xây Dựng Hùng Phát: các công trình đã và '
      'đang thi công, ảnh thực tế có giờ chụp + GPS.\nhttp://test/nt/9-abc',
    );
  });

  test('lấy link hồ sơ năng lực lỗi thì trả null', () async {
    repo.nextError = const ApiException('Mất mạng');

    expect(await controller.portfolioUrl(), isNull);
    expect(controller.error, 'Mất mạng');
  });

  test('bật tắt lưới camera lưu trên máy', () async {
    await controller.setCameraGrid(false);

    expect(controller.cameraGrid, isFalse);
    expect(settings.grid, isFalse);
  });

  test('đọc và bật tắt lưu ảnh vào máy', () async {
    settings.saveToDevice = true;
    await controller.load();
    expect(controller.saveToDevice, isTrue);

    await controller.setSaveToDevice(false);

    expect(controller.saveToDevice, isFalse);
    expect(settings.saveToDevice, isFalse);
  });

  test('xoá tài khoản thành công và thất bại', () async {
    expect(await controller.deleteAccount(), isTrue);
    expect(repo.calls.last, 'deleteAccount');

    repo.nextError = const ApiException('Không xoá được');
    expect(await controller.deleteAccount(), isFalse);
    expect(controller.error, 'Không xoá được');
  });
}
