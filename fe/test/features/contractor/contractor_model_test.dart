import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contractor_json.dart';

void main() {
  test('đọc trang chủ nhà thầu đủ hồ sơ, dự án, công trình, số liệu', () {
    final home = NtHome.fromJson(ntHomeJson());
    expect(home.userName, 'Trần Hùng');
    expect(home.phone, '0905000111');
    expect(home.profile.company, 'Công ty TNHH Xây dựng Hùng Phát');
    expect(home.profile.specialties, ['Nhà phố', 'Biệt thự']);
    expect(home.profile.logoSize, 2);
    expect(home.profile.showBadge, isTrue);
    expect(home.projects.single.name, 'Nhà phố Hải Châu');
    expect(home.sites.single.provinceName, 'Đà Nẵng');
    expect(home.sites.single.coverUrl, startsWith('/api/v1/public/photos/'));
    expect(home.stats.running, 1);
    expect(home.stats.views, 40);
  });

  test('dự án: đổi tình trạng, thời gian về UTC, ảnh bìa', () {
    final p = NtProject.fromJson(ntProjectJson(status: 'hoan_thanh'));
    expect(p.status, NtStatus.hoanThanh);
    expect(p.isDone, isTrue);
    expect(p.progress, 100);
    expect(p.startedOn, DateTime.utc(2026, 11, 20));
    expect(p.lastLog, DateTime.utc(2026, 12, 4, 10, 30));
    expect(p.cover, 31);
    expect(p.coverUrl, '');
    expect(p.houseId, isNull);
    expect(p.hasLocation, isTrue);
  });

  test('tình trạng lạ coi như đang thi công', () {
    expect(NtStatus.fromApi('khac'), NtStatus.dangThiCong);
    expect(NtStatus.hoanThanh.apiValue, 'hoan_thanh');
  });

  test('dự án sai kiểu thì báo dữ liệu hỏng', () {
    final json = {...ntProjectJson(), 'id': 'năm'};
    expect(() => NtProject.fromJson(json), throwsA(isA<ApiException>()));
  });

  test('chi tiết dự án tách ảnh và video của nhật ký', () {
    final d = NtProjectDetail.fromJson(ntDetailJson());
    expect(d.days, 15);
    expect(d.photos.single.logId, 0);
    final log = d.logs.single;
    expect(log.hasGps, isTrue);
    expect(log.photos.single.id, 31);
    expect(log.videos.single.src, '/api/v1/nt/videos/32?e=1&s=x');
    expect(log.videos.single.isVideo, isTrue);
  });

  test('khám phá, kết quả tải lên, link, tỉnh, địa điểm', () {
    final item = NtExploreItem.fromJson(ntExploreJson(mine: true));
    expect(item.company, 'Hùng Phát');
    expect(item.distanceKm, 2.4);
    expect(item.photos.single, endsWith('/photos/31'));
    expect(item.mine, isTrue);
    expect(item.staff, '');

    final up = NtUploadResult.fromJson(ntUploadJson());
    expect(up.logId, 70);
    expect(up.photos, 2);
    expect(up.skipped.single, contains('đã có'));
    expect(NtUploadResult.fromJson(ntUploadJson(logId: null)).logId, isNull);

    final link = NtLink.fromJson({'code': '70-abc', 'path': '/bc/70-abc'});
    expect(link.path, '/bc/70-abc');

    final div = NtDivision.fromJson(ntDivisionsJson.first);
    expect(div.full, 'Thành phố Đà Nẵng');
    expect(div.wards, hasLength(2));

    final place = NtPlace.fromJson({'name': 'A', 'lat': 16, 'lng': 108});
    expect(place.lat, 16.0);
  });

  test('báo cáo công khai đọc cả nhật ký trước đây', () {
    final r = NtPublicReport.fromJson(ntPublicReportJson());
    expect(r.company, 'Hùng Phát');
    expect(r.status, NtStatus.dangThiCong);
    expect(r.total, 18);
    expect(r.logAddress, contains('Lê Lợi'));
    expect(r.earlier.single.note, 'Đổ móng');
  });

  test('dữ liệu tạo dự án: chỉ gửi năm hoàn thành khi đã hoàn thành', () {
    const done = NtProjectInput(
      name: 'Biệt thự',
      province: 'Đà Nẵng',
      ward: 'Phường Hải Châu',
      street: '1 Trần Phú',
      kind: 'Biệt thự',
      status: NtStatus.hoanThanh,
      finishedYear: 2024,
      progress: 50,
      lat: 16.1,
      lng: 108.2,
    );
    expect(done.toJson(), {
      'name': 'Biệt thự',
      'province': 'Đà Nẵng',
      'ward': 'Phường Hải Châu',
      'street': '1 Trần Phú',
      'kind': 'Biệt thự',
      'status': 'hoan_thanh',
      'finished_year': 2024,
      'lat': 16.1,
      'lng': 108.2,
    });
    const running = NtProjectInput(name: 'A', progress: 60, finishedYear: 2020);
    final json = running.toJson();
    expect(json['progress'], 60);
    expect(json.containsKey('finished_year'), isFalse);
    expect(json.containsKey('lat'), isFalse);
  });

  test('đổi tình trạng giữ tên, địa chỉ, loại của dự án', () {
    final p = NtProject.fromJson(ntProjectJson());
    final json = NtProjectInput.withStatus(p, NtStatus.hoanThanh).toJson();
    expect(json['name'], 'Nhà phố Hải Châu');
    expect(json['address'], '12 Lê Lợi, Phường Hải Châu, Đà Nẵng');
    expect(json['kind'], 'Nhà phố');
    expect(json['status'], 'hoan_thanh');
    expect(json['province'], '');
  });

  test('meta nhật ký ghi giờ Việt Nam', () {
    final meta = NtLogMeta(
      takenAt: DateTime.utc(2026, 12, 4, 10, 5),
      lat: 16.06,
      lng: 108.22,
      address: '12 Lê Lợi',
    );
    expect(meta.toJson(), {
      't': '2026-12-04 17:05',
      'lat': 16.06,
      'lng': 108.22,
      'addr': '12 Lê Lợi',
    });
  });
}
