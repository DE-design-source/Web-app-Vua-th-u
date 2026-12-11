import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

Map<String, Object?> _point(int id, String lastAt, {Object? cover}) => {
  'id': id,
  'lat': 10.7,
  'lng': 106.6,
  'address': 'Số $id, P. Tân Định, TP. Hồ Chí Minh',
  'contractor': 'Nhà thầu $id',
  'stage': 'Xây phần thô',
  'province': 'VN79',
  'approx': false,
  'ctv_name': '',
  'at': lastAt,
  'last_at': lastAt,
  'cover_id': null,
  'cover_url': cover,
};

void main() {
  test('Trang chủ khách: danh sách công khai, mới chụp trước', () async {
    final server = FakeServer()
      ..on('GET /public/map', {
        'points': [
          _point(7, '2026-11-01T09:00:00+07:00'),
          _point(8, '2026-12-05T09:00:00+07:00', cover: '/api/v1/public/p/8'),
        ],
        'stale_days': 0,
      });
    final list = await ApiSiteRepository(server.client()).publicList();
    expect([for (final p in list.points) p.id], [8, 7]);
    expect(list.staleDays, 30);
    final first = list.points.first;
    expect(first.coverUrl, '/api/v1/public/p/8');
    expect(first.street, 'Số 8');
    expect(first.area, 'P. Tân Định, TP. Hồ Chí Minh');
    expect(first.contractor, 'Nhà thầu 8');
    expect(list.points.last.coverUrl, '');
  });

  test('bản đồ công khai giữ mã công trình để mở chi tiết', () async {
    final server = FakeServer()
      ..on('GET /public/map', {
        'points': [_point(7, '2026-12-01T09:00:00+07:00')],
        'stale_days': 30,
      });
    final map = await ApiSiteRepository(server.client()).publicSites();
    expect(map.others.single.id, 7);
  });

  test('chi tiết công trình công khai', () async {
    final server = FakeServer()
      ..on('GET /public/projects/7', {
        'id': 7,
        'address': '44E Võ Thị Sáu',
        'province_name': 'TP. Hồ Chí Minh',
        'stage': 'Xây phần thô',
        'floors': null,
        'contractor': 'Thiết Thạch',
        'at': '2026-12-09T17:52:38.49+07:00',
        'lat': 10.78,
        'lng': 106.69,
        'photos': [
          {'url': '/api/v1/public/photos/1?s=a', 'time': '2026-12-09 17:52'},
        ],
      });
    final site = await ApiSiteRepository(server.client()).publicSite(7);

    expect(server.calls, ['GET /public/projects/7']);
    expect(site.address, '44E Võ Thị Sáu');
    expect(site.provinceName, 'TP. Hồ Chí Minh');
    expect(site.floors, isNull);
    expect(site.lat, 10.78);
    expect(site.photos.single.path, '/api/v1/public/photos/1?s=a');
    expect(site.photos.single.time, '2026-12-09 17:52');
  });

  test('công trình không có: báo lỗi của máy chủ', () async {
    final server = FakeServer()
      ..fail('GET /public/projects/8', 404, error('Không tìm thấy công trình'));
    await expectLater(
      ApiSiteRepository(server.client()).publicSite(8),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Không tìm thấy công trình',
        ),
      ),
    );
  });

  test('link ảnh: thêm địa chỉ máy chủ vào đường dẫn tương đối', () {
    final repo = ApiSiteRepository(FakeServer().client());
    expect(
      repo.webUrl('/api/v1/public/photos/1?s=a'),
      'http://test/api/v1/public/photos/1?s=a',
    );
    expect(repo.webUrl(''), '');
    expect(repo.webUrl('https://x.vn/a.jpg'), 'https://x.vn/a.jpg');
  });
}
