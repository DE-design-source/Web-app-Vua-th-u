import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';
import 'fake_contractor_repository.dart';

void main() {
  group('homeGreeting / homeToday', () {
    test('lời chào theo giờ Việt Nam', () {
      expect(homeGreeting(DateTime.utc(2026, 12, 5, 1)), 'Chào buổi sáng!');
      expect(homeGreeting(DateTime.utc(2026, 12, 5, 5)), 'Chào buổi trưa!');
      expect(homeGreeting(DateTime.utc(2026, 12, 5, 8)), 'Chào buổi chiều!');
      expect(homeGreeting(DateTime.utc(2026, 12, 5, 12)), 'Chào buổi tối!');
    });

    test('ngày hôm nay có thứ, ngày, tháng', () {
      expect(homeToday(DateTime.utc(2026, 12, 5, 3)), 'Thứ Bảy, 5 tháng 12');
      expect(homeToday(DateTime.utc(2026, 12, 6, 18)), 'Thứ Hai, 7 tháng 12');
    });
  });

  group('ContractorHomeController', () {
    test('tải trang chủ: có dự án, công trình, tên công ty', () async {
      final repo = FakeContractorRepository();
      final controller = ContractorHomeController(repo);
      addTearDown(controller.dispose);
      expect(controller.loading, isTrue);
      await controller.load();
      expect(repo.calls, ['home']);
      expect(controller.loading, isFalse);
      expect(controller.projects.single.name, 'Nhà phố Hải Châu');
      expect(controller.sites.single.id, 88);
      expect(controller.company, 'Công ty TNHH Xây dựng Hùng Phát');
      expect(controller.isEmpty, isFalse);
    });

    test('chưa có tên công ty thì dùng tên người dùng', () async {
      final repo = FakeContractorRepository()
        ..homeData = NtHome.fromJson({
          ...ntHomeJson(projects: [], sites: []),
          'profile': ntProfileJson(company: ''),
        });
      final controller = ContractorHomeController(repo);
      addTearDown(controller.dispose);
      await controller.load();
      expect(controller.company, 'Trần Hùng');
      expect(controller.isEmpty, isTrue);
    });

    test('lỗi tải giữ dữ liệu cũ và báo lỗi', () async {
      final repo = FakeContractorRepository();
      final controller = ContractorHomeController(repo);
      addTearDown(controller.dispose);
      await controller.load();
      repo.nextError = const ApiException('Mất kết nối');
      await controller.load();
      expect(controller.error, 'Mất kết nối');
      expect(controller.home, isNotNull);
      await controller.load();
      expect(controller.error, isEmpty);
    });

    test('nhận công trình: khoá khi đang gửi, trả về dự án', () async {
      final gate = Completer<void>();
      final repo = FakeContractorRepository();
      final controller = ContractorHomeController(repo);
      addTearDown(controller.dispose);
      await controller.load();
      final site = controller.sites.single;
      repo.gate = gate.future;
      final pending = controller.claim(site);
      expect(controller.claiming, 88);
      expect(await controller.claim(site), isNull);
      gate.complete();
      final project = await pending;
      expect(project?.id, 5);
      expect(controller.claiming, isNull);
      expect(repo.calls.where((c) => c == 'claimSite 88'), hasLength(1));
    });

    test('nhận công trình lỗi: trả null, có câu báo', () async {
      final repo = FakeContractorRepository();
      final controller = ContractorHomeController(repo);
      addTearDown(controller.dispose);
      await controller.load();
      repo.nextError = const ApiException('Công trình đã có nhà thầu khác.');
      expect(await controller.claim(controller.sites.single), isNull);
      expect(controller.notice, 'Công trình đã có nhà thầu khác.');
      expect(controller.claiming, isNull);
    });
  });
}
