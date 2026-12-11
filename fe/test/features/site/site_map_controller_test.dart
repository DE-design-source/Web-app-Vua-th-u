import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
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

  test(
    'tìm địa điểm: một kết quả thì khoanh vùng, đếm công trình trong bán kính',
    () async {
      final c = await _loaded();
      expect(await c.find('Đà Nẵng'), '');
      expect(c.place?.name, 'Đà Nẵng');
      expect(c.countAround(), (total: 2, stale: 0));
      c.setRadius(5000);
      expect(c.countAround(), (total: 2, stale: 0));
      c.clearSearch();
      expect((c.hits, c.place), (null, null));
    },
  );

  test('nhiều kết quả: chờ chọn; chọn lại được kết quả khác', () async {
    final c = await _loaded();
    await c.find('Lê Lợi');
    expect(c.hits, hasLength(2));
    expect(c.place, isNull);
    c.pick(c.hits?.last);
    expect(c.place?.name, 'Lê Lợi, Huế');
    expect(c.countAround().total, 0);
    c.pick(null);
    expect(c.hits, hasLength(2));
  });

  test(
    'không thấy: câu báo như app cũ; dưới 3 chữ thì không gọi máy chủ',
    () async {
      final repository = FakeSiteRepository(sampleSites);
      final c = SiteMapController(repository, const FakeLocationService());
      await c.load();
      expect(await c.find('ab'), '');
      expect(repository.searches, isEmpty);
      expect(
        await c.find(' abc '),
        'Không thấy địa điểm này. Ghi rõ hơn: số nhà, tên đường, phường, tỉnh.',
      );
      expect(repository.searches, ['abc']);
    },
  );

  test('đếm cả số cần cập nhật trong vùng', () async {
    final c = SiteMapController(
      FakeSiteRepository(
        const SiteMapModel(
          mine: [],
          others: [
            OtherSiteModel(lat: 16, lng: 108, recent: true),
            OtherSiteModel(lat: 16.001, lng: 108, recent: false),
            OtherSiteModel(lat: 17, lng: 108, recent: false),
          ],
          dupDays: 30,
        ),
      ),
      const FakeLocationService(),
    );
    await c.load();
    await c.find('Đà Nẵng');
    expect(c.countAround(), (total: 2, stale: 1));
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
