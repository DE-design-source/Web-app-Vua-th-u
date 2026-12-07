import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/contractor_site_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  final site = NtSite.fromJson(ntSiteJson());

  group('NtSiteDetail', () {
    test('đọc đủ trường, ảnh lấy link công khai', () {
      final d = NtSiteDetail.fromJson(ntSiteDetailJson());
      expect(d.id, 88);
      expect(d.address, '45 Nguyễn Văn Linh, Phường Thanh Khê, Đà Nẵng');
      expect(d.provinceName, 'Đà Nẵng');
      expect(d.stage, 'Xây phần thô');
      expect(d.floors, 3);
      expect(d.contractor, 'Hùng Phát');
      expect(d.at, DateTime.utc(2026, 12, 1, 2));
      expect(d.hasLocation, isTrue);
      expect(d.photos, [
        '/api/v1/public/photos/700?s=abc',
        '/api/v1/public/photos/701?s=def',
      ]);
    });

    test('trường trống hoặc null không lỗi, bỏ ảnh không có link', () {
      final d = NtSiteDetail.fromJson({
        'id': 1,
        'address': null,
        'floors': null,
        'lat': null,
        'lng': null,
        'photos': [
          {'url': ''},
          {'time': '2026-12-01 09:00'},
        ],
      });
      expect(d.address, '');
      expect(d.floors, isNull);
      expect(d.hasLocation, isFalse);
      expect(d.photos, isEmpty);
    });
  });

  test('máy chủ: chi tiết công trình gọi /public/projects/{id}', () async {
    final server = FakeServer()
      ..on('GET /public/projects/88', ntSiteDetailJson());
    final repo = ApiContractorRepository(server.client()..token = 'tk');
    expect((await repo.siteDetail(88)).floors, 3);
    expect(server.calls.last, 'GET /public/projects/88');
  });

  group('ContractorSiteController', () {
    late FakeContractorRepository repo;
    late ContractorSiteController controller;

    setUp(() {
      repo = FakeContractorRepository();
      controller = ContractorSiteController(repo, site);
    });

    tearDown(() => controller.dispose());

    test('tải chi tiết theo id công trình, ảnh thành link đầy đủ', () async {
      await controller.load();
      expect(repo.calls, ['siteDetail 88']);
      expect(controller.loading, isFalse);
      expect(controller.detail?.stage, 'Xây phần thô');
      expect(controller.photos.map((p) => p.url), [
        'http://test/api/v1/public/photos/700?s=abc',
        'http://test/api/v1/public/photos/701?s=def',
      ]);
    });

    test('tải lỗi thì giữ câu báo, tải lại được', () async {
      repo.nextError = const ApiException('Không tìm thấy công trình.');
      await controller.load();
      expect(controller.detail, isNull);
      expect(controller.loadError, 'Không tìm thấy công trình.');
      await controller.load();
      expect(controller.loadError, isEmpty);
      expect(controller.detail, isNotNull);
    });

    test('nhận công trình trả dự án mới', () async {
      final project = await controller.claim();
      expect(repo.calls, ['claimSite 88']);
      expect(project?.id, repo.detailData.project.id);
      expect(controller.claiming, isFalse);
      expect(controller.notice, isEmpty);
    });

    test('nhận lỗi thì trả null và đặt câu báo', () async {
      repo.nextError = const ApiException('Công trình đã có nhà thầu khác.');
      expect(await controller.claim(), isNull);
      expect(controller.notice, 'Công trình đã có nhà thầu khác.');
    });

    test('đang nhận thì không gửi lần nữa', () async {
      final first = controller.claim();
      expect(controller.claiming, isTrue);
      expect(await controller.claim(), isNull);
      await first;
      expect(repo.calls, ['claimSite 88']);
    });
  });
}
