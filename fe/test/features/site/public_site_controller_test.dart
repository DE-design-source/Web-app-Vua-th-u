import 'package:buildmap/features/site/public_site_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_site_repository.dart';

FakeSiteRepository _repo({int failures = 0}) => FakeSiteRepository(
  const SiteMapModel(mine: [], others: [], dupDays: 30),
  failures: failures,
);

void main() {
  test('chi tiết: tải đúng công trình', () async {
    final repo = _repo();
    final controller = PublicSiteController(repo, 41);
    addTearDown(controller.dispose);
    await controller.load();
    expect(repo.detailCalls, [41]);
    expect(controller.data?.id, 41);
    expect(controller.loading, isFalse);
  });

  test('chi tiết: lỗi thì giữ câu báo', () async {
    final controller = PublicSiteController(_repo(failures: 1), 41);
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.data, isNull);
    expect(controller.error, 'Mất mạng');
  });
}
