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
  _ageChipTests();
  test('đếm từng nhóm ghim', () async {
    final c = await _loaded();
    expect(c.count(SiteFilter.all), 5);
    expect(c.count(SiteFilter.mine), 2);
    expect(c.count(SiteFilter.recent), 4);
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

void _ageChipTests() {
  // Góp ý: "Tất cả 558" bằng "Chưa quá 30 ngày 558". Chip theo ngày nay đếm cả công trình
  // của tôi nên Tất cả = Chưa quá + Quá; mọi công trình mới chụp thì Quá là 0.
  test(
    'chip theo ngày gồm cả công trình của tôi, cộng lại bằng Tất cả',
    () async {
      final c = SiteMapController(
        FakeSiteRepository(
          SiteMapModel(
            mine: [
              mySite(1, 'Mới'),
              MySiteModel(
                id: 2,
                lat: 16,
                lng: 108,
                status: 'draft',
                address: 'Cũ',
                lastAt: DateTime.utc(2026, 10),
                recent: false,
              ),
            ],
            others: const [OtherSiteModel(lat: 10, lng: 106, recent: true)],
            dupDays: 30,
          ),
        ),
        const FakeLocationService(),
      );
      await c.load();
      expect(c.count(SiteFilter.all), 3);
      expect(c.count(SiteFilter.recent), 2);
      expect(c.count(SiteFilter.stale), 1);
      expect(
        c.count(SiteFilter.recent) + c.count(SiteFilter.stale),
        c.count(SiteFilter.all),
      );
    },
  );

  test('mọi công trình đều mới chụp: Quá N ngày là 0', () async {
    final c = SiteMapController(
      FakeSiteRepository(
        SiteMapModel(
          mine: [mySite(1, 'A')],
          others: const [OtherSiteModel(lat: 10, lng: 106, recent: true)],
          dupDays: 30,
        ),
      ),
      const FakeLocationService(),
    );
    await c.load();
    expect(c.count(SiteFilter.all), c.count(SiteFilter.recent));
    expect(c.count(SiteFilter.stale), 0);
  });
}
