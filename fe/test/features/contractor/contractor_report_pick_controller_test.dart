import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_pick_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  FakeContractorRepository repoWith() => FakeContractorRepository()
    ..projectsData = [
      NtProject.fromJson(ntProjectJson()),
      NtProject.fromJson(
        ntProjectJson(id: 6, name: 'Biệt thự Sơn Trà', status: 'hoan_thanh'),
      ),
    ];

  test('tải dự án và lọc theo trạng thái', () async {
    final repo = repoWith();
    final controller = ContractorReportPickController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    expect(repo.calls, ['projects']);
    expect(controller.items, hasLength(2));
    controller.select(NtStatus.hoanThanh);
    expect(controller.items.single.name, 'Biệt thự Sơn Trà');
    controller.select(null);
    expect(controller.items, hasLength(2));
  });

  test('lỗi tải: có câu báo, chưa có danh sách', () async {
    final repo = repoWith()..nextError = const ApiException('Mất kết nối');
    final controller = ContractorReportPickController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.rows, isNull);
    expect(controller.error, 'Mất kết nối');
  });

  test('nhật ký mới nhất của dự án', () async {
    final repo = repoWith();
    final controller = ContractorReportPickController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    expect(await controller.latestLog(controller.items.first), 70);
    expect(repo.calls.last, 'project 5');
    expect(controller.opening, isNull);
  });

  test('dự án chưa có nhật ký: nhắc chụp, không gọi máy chủ', () async {
    final repo = FakeContractorRepository()
      ..projectsData = [
        NtProject.fromJson({...ntProjectJson(), 'logs': 0}),
      ];
    final controller = ContractorReportPickController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    expect(await controller.latestLog(controller.items.single), isNull);
    expect(controller.notice, contains('Dự án này chưa có nhật ký'));
    expect(repo.calls, ['projects']);
  });

  test('chi tiết không có nhật ký hoặc lỗi: trả null', () async {
    final repo = repoWith()
      ..detailData = NtProjectDetail.fromJson({...ntDetailJson(), 'logs': []});
    final controller = ContractorReportPickController(repo);
    addTearDown(controller.dispose);
    await controller.load();
    expect(await controller.latestLog(controller.items.first), isNull);
    repo.nextError = const ApiException('Không thấy dự án');
    expect(await controller.latestLog(controller.items.first), isNull);
    expect(controller.notice, 'Không thấy dự án');
  });
}
