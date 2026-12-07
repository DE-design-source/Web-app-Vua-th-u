import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

Map<String, Object?> _point(int id, String at, String lastAt) => {
  'id': id,
  'lat': 16.05,
  'lng': 108.2,
  'address': 'Số $id',
  'contractor': 'Nhà thầu A',
  'stage': 'Xây phần thô',
  'province': '48',
  'approx': false,
  'ctv_name': '',
  'at': at,
  'last_at': lastAt,
  'cover_id': null,
  'cover_url': '/api/v1/public/photos/1?s=abc',
};

void main() {
  final now = DateTime.utc(2026, 12, 5);

  test('đọc bản đồ công khai: mới theo lần chụp gần nhất', () async {
    final server = FakeServer()
      ..on('GET /public/map', {
        'points': [
          _point(1, '2026-10-01T09:00:00+07:00', '2026-11-20T09:00:00+07:00'),
          _point(2, '2026-09-01T09:00:00+07:00', '2026-09-01T09:00:00+07:00'),
        ],
        'provinces': <Object>[],
        'province': '',
        'ctv': 0,
        'ctvs': <Object>[],
        'stale_days': 30,
      });
    final map = await ApiSiteRepository(
      server.client(),
      now: () => now,
    ).publicSites();

    expect(server.calls, ['GET /public/map']);
    expect(map.mine, isEmpty);
    expect(map.dupDays, 30);
    expect(map.others.map((s) => s.recent), [true, false]);
    expect(map.others.first.lat, 16.05);
    expect(map.others.first.lng, 108.2);
  });

  test('thiếu last_at thì tính theo at', () async {
    final server = FakeServer()
      ..on('GET /public/map', {
        'points': [
          {'lat': 10, 'lng': 106, 'at': '2026-12-01T08:00:00+07:00'},
        ],
        'stale_days': 30,
      });
    final map = await ApiSiteRepository(
      server.client(),
      now: () => now,
    ).publicSites();
    expect(map.others.single.recent, isTrue);
  });

  test('sai kiểu dữ liệu thì báo lỗi dữ liệu', () async {
    final server = FakeServer()
      ..on('GET /public/map', {
        'points': [
          {'lat': '10', 'lng': 106, 'at': '2026-12-01T08:00:00+07:00'},
        ],
        'stale_days': 30,
      });
    await expectLater(
      ApiSiteRepository(server.client(), now: () => now).publicSites(),
      throwsA(isA<ApiException>()),
    );
  });
}
