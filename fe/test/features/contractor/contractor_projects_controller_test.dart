import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_projects_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

FakeContractorRepository _repo() => FakeContractorRepository()
  ..homeData = NtHome.fromJson(
    ntHomeJson(
      projects: [
        ntProjectJson(),
        {
          ...ntProjectJson(
            id: 6,
            name: 'Biệt thự Sơn Trà',
            status: 'hoan_thanh',
          ),
          'lat': null,
          'lng': null,
          'logs': 2,
        },
      ],
    ),
  );

void main() {
  test(
    'tải trang chủ: dự án, đếm theo tình trạng, công trình ghi nhận',
    () async {
      final repo = _repo();
      final c = ContractorProjectsController(repo);
      addTearDown(c.dispose);

      await c.load();

      expect(repo.calls, ['home']);
      expect(c.loading, isFalse);
      expect(c.projects.map((p) => p.id), [5, 6]);
      expect(c.count(null), 2);
      expect(c.count(NtStatus.dangThiCong), 1);
      expect(c.count(NtStatus.hoanThanh), 1);
      expect(c.sites.map((s) => s.id), [88]);
      expect(c.totalProjects, 3);
      expect(c.totalLogs, c.all.first.logs + 2);
      expect(c.company, 'Công ty TNHH Xây dựng Hùng Phát');
    },
  );

  test('lọc Hoàn thành chỉ còn dự án xong, ẩn công trình ghi nhận', () async {
    final c = ContractorProjectsController(_repo());
    addTearDown(c.dispose);
    await c.load();

    c.select(NtStatus.hoanThanh);

    expect(c.projects.map((p) => p.name), ['Biệt thự Sơn Trà']);
    expect(c.sites, isEmpty);
  });

  test('bản đồ chỉ gồm dự án có toạ độ, bật tắt được', () async {
    final c = ContractorProjectsController(_repo());
    addTearDown(c.dispose);
    await c.load();

    expect(c.located.map((p) => p.id), [5]);
    c.toggleMap();
    expect(c.showMap, isTrue);
    c.toggleMap();
    expect(c.showMap, isFalse);
  });

  test('lỗi tải lần đầu giữ câu báo, chưa có dữ liệu', () async {
    final repo = _repo()..nextError = const ApiException('Mất mạng');
    final c = ContractorProjectsController(repo);
    addTearDown(c.dispose);

    await c.load();

    expect(c.home, isNull);
    expect(c.error, 'Mất mạng');
    expect(c.loading, isFalse);
  });

  test('chia sẻ hồ sơ năng lực trả lời nhắn có tên công ty và link', () async {
    final repo = _repo();
    final c = ContractorProjectsController(repo);
    addTearDown(c.dispose);
    await c.load();

    final text = await c.portfolioText();

    expect(repo.calls.last, 'portfolio');
    expect(text, contains('Hồ sơ năng lực Công ty TNHH Xây dựng Hùng Phát'));
    expect(text, endsWith('\nhttp://test/nt/9-abc'));
  });

  test('chia sẻ lỗi trả null và giữ câu báo', () async {
    final repo = _repo()..nextError = const ApiException('Hết phiên');
    final c = ContractorProjectsController(repo);
    addTearDown(c.dispose);

    expect(await c.portfolioText(), isNull);
    expect(c.actionError, 'Hết phiên');
    expect(c.busy, isFalse);
  });

  test('nhận công trình ghi nhận trả mã dự án để chụp nhật ký', () async {
    final repo = _repo();
    final c = ContractorProjectsController(repo);
    addTearDown(c.dispose);

    expect(await c.claimSite(88), 5);
    expect(repo.calls, ['claimSite 88']);
  });
}
