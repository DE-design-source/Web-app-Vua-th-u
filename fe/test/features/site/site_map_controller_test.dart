import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'fake_site_repository.dart';

Future<SiteMapController> _loaded() async {
  final controller = SiteMapController(
    FakeSiteRepository(sampleSites),
    const FakeLocationService(),
  );
  await controller.load();
  return controller;
}

void main() {
  test('đếm từng nhóm ghim', () async {
    final c = await _loaded();
    expect(c.count(SiteFilter.all), 5);
    expect(c.count(SiteFilter.mine), 2);
    expect(c.count(SiteFilter.recent), 2);
    expect(c.count(SiteFilter.stale), 1);
  });

  test('chọn chip chỉ hiện nhóm đó', () async {
    final c = await _loaded();
    expect((c.showMine, c.showRecent, c.showStale), (true, true, true));
    c.select(SiteFilter.mine);
    expect((c.showMine, c.showRecent, c.showStale), (true, false, false));
    c.select(SiteFilter.recent);
    expect((c.showMine, c.showRecent, c.showStale), (false, true, false));
    c.select(SiteFilter.stale);
    expect((c.showMine, c.showRecent, c.showStale), (false, false, true));
    c.select(SiteFilter.all);
    expect((c.showMine, c.showRecent, c.showStale), (true, true, true));
  });

  test('tìm không dấu, không phân biệt hoa thường', () async {
    final c = await _loaded();
    expect(c.search('da nang').map((s) => s.id), [1]);
    expect(c.search('  LÊ LỢI ').map((s) => s.id), [1]);
    expect(c.search('nguyen hue').map((s) => s.id), [2]);
    expect(c.search('Hà Nội'), isEmpty);
    expect(c.search('   '), isEmpty);
  });

  test('tìm thấy khi đang lọc nhóm khác thì về Tất cả', () async {
    final c = await _loaded();
    c.select(SiteFilter.stale);
    expect(c.search('hue'), hasLength(1));
    expect(c.filter, SiteFilter.all);
  });

  test('bỏ dấu đủ bảng chữ tiếng Việt', () {
    expect(foldVietnamese('ĐẶNG Thị Ữ Ỳ ỗ'), 'dang thi u y o');
  });

  test('bỏ dấu cả chữ dạng tổ hợp (NFD)', () {
    const decomposed = 'Đà Nẵng';
    expect(foldVietnamese(decomposed), 'da nang');
    expect(foldVietnamese('Đà Nẵng'), 'da nang');
  });

  test('lỗi tải giữ câu báo', () async {
    final c = SiteMapController(
      FakeSiteRepository(sampleSites, failures: 1),
      const FakeLocationService(),
    );
    await c.load();
    expect(c.data, isNull);
    expect(c.error, 'Mất mạng');
    expect(c.count(SiteFilter.all), 0);
  });

  test('khách tải bản đồ công khai, không gọi bản đồ CTV', () async {
    final repository = FakeSiteRepository(sampleSites);
    final c = SiteMapController(
      repository,
      const FakeLocationService(),
      guest: true,
    );
    await c.load();
    expect((repository.publicCalls, repository.calls), (1, 0));
    expect(c.count(SiteFilter.all), 2);
    expect(c.count(SiteFilter.mine), 0);
    expect(c.count(SiteFilter.recent), 1);
    expect(c.count(SiteFilter.stale), 1);
  });
}
