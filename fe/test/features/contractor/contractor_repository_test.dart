import 'dart:convert';
import 'dart:typed_data';

import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../support/fakes.dart';
import 'contractor_json.dart';

UploadFile _file(String name) =>
    UploadFile(name: name, bytes: Uint8List.fromList([1, 2, 3]));

void main() {
  late FakeServer server;
  late ApiContractorRepository repo;
  http.Request? last;

  void capture(String key, Object? data, {int status = 200}) =>
      server.routes[key] = (request) {
        last = request;
        return (status, ok(data));
      };

  setUp(() {
    server = FakeServer();
    repo = ApiContractorRepository(server.client()..token = 'tk');
    last = null;
  });

  test('trang chủ và danh sách dự án lọc theo tình trạng', () async {
    server.on('GET /nt/home', ntHomeJson());
    capture('GET /nt/projects', {
      'rows': [ntProjectJson()],
    });
    expect((await repo.home()).stats.logs, 4);
    final rows = await repo.projects(status: NtStatus.dangThiCong);
    expect(rows.single.id, 5);
    expect(last?.url.queryParameters, {'status': 'dang_thi_cong'});
    await repo.projects();
    expect(last?.url.queryParameters, isEmpty);
  });

  test('lưu hồ sơ công ty gửi đúng trường và trả câu báo', () async {
    capture('PUT /nt/profile', {
      'message': 'Đã lưu hồ sơ công ty.',
      'profile': ntProfileJson(),
    });
    final saved = await repo.saveProfile(
      company: 'Hùng Phát',
      specialties: ['Nhà phố'],
      regions: 'Đà Nẵng',
      years: 12,
    );
    expect(saved.message, 'Đã lưu hồ sơ công ty.');
    expect(saved.value.verified, isTrue);
    expect(jsonDecode(last?.body ?? ''), {
      'company': 'Hùng Phát',
      'regions': 'Đà Nẵng',
      'years': 12,
      'specialties': ['Nhà phố'],
    });
  });

  test('tạo, xem, sửa, xoá dự án', () async {
    capture('POST /nt/projects', {
      'message': 'Đã tạo dự án A.',
      'project': ntProjectJson(),
    }, status: 201);
    final created = await repo.createProject(const NtProjectInput(name: 'A'));
    expect(created.message, 'Đã tạo dự án A.');
    expect(jsonDecode(last?.body ?? '')['status'], 'dang_thi_cong');

    server.on('GET /nt/projects/5', ntDetailJson());
    expect((await repo.project(5)).logs.single.id, 70);

    server.on('PUT /nt/projects/5', {
      'message': 'Đã lưu dự án.',
      'project': ntProjectJson(status: 'hoan_thanh'),
    });
    final updated = await repo.updateProject(
      5,
      NtProjectInput.withStatus(created.value, NtStatus.hoanThanh),
    );
    expect(updated.value.isDone, isTrue);

    server.on('DELETE /nt/projects/5', {'message': 'Đã xoá dự án A.'});
    expect(await repo.deleteProject(5), 'Đã xoá dự án A.');
  });

  test('tải ảnh dự án và nhật ký bằng phần files kèm note, meta', () async {
    capture('POST /nt/projects/5/photos', ntUploadJson(logId: null));
    final photos = await repo.addProjectPhotos(5, [_file('du-an-1.jpg')]);
    expect(photos.logId, isNull);
    expect(last?.body, contains('name="files"; filename="du-an-1.jpg"'));

    capture('POST /nt/projects/5/logs', ntUploadJson(), status: 201);
    final result = await repo.addLog(
      5,
      note: 'Cốp pha. Lắp cột',
      meta: NtLogMeta(takenAt: DateTime.utc(2026, 12, 4, 10), lat: 16.06),
      files: [_file('nhat-ky-1.jpg'), _file('clip.mp4')],
    );
    expect(result.logId, 70);
    final body = last?.body ?? '';
    expect(body, contains('name="note"'));
    expect(body, contains('"t":"2026-12-04 17:00"'));
    expect(body, contains('filename="clip.mp4"'));
  });

  test('xoá nhật ký, link báo cáo và trang báo cáo công khai', () async {
    server
      ..on('DELETE /nt/projects/5/logs/70', {'message': 'Đã xoá nhật ký.'})
      ..on('GET /nt/projects/5/logs/70/report', {
        'code': '70-abc',
        'path': '/bc/70-abc',
      })
      ..on('GET /public/bc/70-abc', ntPublicReportJson());
    expect(await repo.deleteLog(5, 70), 'Đã xoá nhật ký.');
    final link = await repo.logReport(5, 70);
    expect(repo.webUrl(link.path), 'http://test/bc/70-abc');
    expect((await repo.publicReport(link.code)).days, 15);
  });

  test('công trình Vua Thầu ghi nhận và nhận thành dự án', () async {
    server
      ..on('GET /nt/sites', {
        'rows': [ntSiteJson()],
      })
      ..on('POST /nt/sites/88/claim', {'project': ntProjectJson(id: 9)});
    expect((await repo.sites()).single.id, 88);
    expect((await repo.claimSite(88)).id, 9);
  });

  test('hồ sơ năng lực, logo trên ảnh', () async {
    server.on('GET /nt/portfolio', {'code': '9-abc', 'path': '/nt/9-abc'});
    expect((await repo.portfolio()).path, '/nt/9-abc');

    capture('PUT /nt/branding', {
      'profile': ntProfileJson(),
      'message': 'Đã lưu logo trên ảnh.',
    });
    await repo.saveBranding(brand: 'HP', size: 3, badge: false);
    expect(jsonDecode(last?.body ?? ''), {
      'brand': 'HP',
      'size': 3,
      'badge': false,
    });

    capture('POST /nt/logo', {
      'profile': ntProfileJson(hasLogo: true),
      'message': 'Đã tải logo lên.',
    });
    final up = await repo.uploadLogo(_file('logo.png'));
    expect(up.value.hasLogo, isTrue);
    expect(last?.body, contains('name="file"; filename="logo.png"'));

    server.on('DELETE /nt/logo', {
      'profile': ntProfileJson(),
      'message': 'Đã bỏ logo.',
    });
    expect((await repo.deleteLogo()).message, 'Đã bỏ logo.');

    server.routes['GET /nt/logo'] = (_) => (200, 'png');
    expect(utf8.decode(await repo.logoBytes()), '"png"');
  });

  test('khám phá gửi câu tìm, bộ lọc và vị trí', () async {
    capture('GET /nt/explore', {
      'items': [ntExploreJson()],
    });
    final items = await repo.explore(
      query: ' Hùng ',
      filter: 'near',
      lat: 16,
      lng: 108,
    );
    expect(items.single.logId, 70);
    expect(last?.url.queryParameters, {
      'q': 'Hùng',
      'filter': 'near',
      'lat': '16.0',
      'lng': '108.0',
    });
    await repo.explore();
    expect(last?.url.queryParameters, isEmpty);
  });

  test(
    'danh sách tỉnh không có phong bì, tải 1 lần; lỗi thì tải lại',
    () async {
      server.fail('GET /geo/divisions', 503, error('Bận'));
      await expectLater(repo.divisions(), throwsA(isA<ApiException>()));
      server.routes['GET /geo/divisions'] = (_) => (200, ntDivisionsJson);
      expect((await repo.divisions()).first.name, 'Đà Nẵng');
      await repo.divisions();
      expect(
        server.calls.where((c) => c == 'GET /geo/divisions'),
        hasLength(2),
      );
    },
  );

  test('địa chỉ theo toạ độ, tìm địa điểm, xoá tài khoản', () async {
    server
      ..on('GET /geocode', {'address': '12 Lê Lợi'})
      ..on('GET /public/geo/search', {
        'sites': <Object>[],
        'places': [
          {'name': 'Hải Châu', 'lat': 16.06, 'lng': 108.22},
        ],
      })
      ..on('DELETE /me', {'message': 'Đã xoá tài khoản.'});
    expect(await repo.geocode(16, 108), '12 Lê Lợi');
    expect((await repo.searchPlace('Hải Châu'))?.lng, 108.22);
    await repo.deleteAccount();
    expect(server.calls.last, 'DELETE /me');
  });

  test('link ảnh cần token, ảnh bìa công khai và video', () {
    expect(repo.photoUrl(31), 'http://test/api/v1/nt/photos/31?size=small');
    expect(repo.photoUrl(31, small: false), 'http://test/api/v1/nt/photos/31');
    expect(repo.photoHeaders, {'Authorization': 'Bearer tk'});
    final own = repo.coverSource(31, '');
    expect(own?.headers, {'Authorization': 'Bearer tk'});
    final public = repo.coverSource(null, '/api/v1/public/photos/7?s=x');
    expect(public?.url, 'http://test/api/v1/public/photos/7?s=x');
    expect(public?.headers, isEmpty);
    expect(repo.coverSource(null, ''), isNull);
    expect(
      repo.videoUri('/api/v1/nt/videos/32?e=1&s=x').toString(),
      'http://test/api/v1/nt/videos/32?e=1&s=x',
    );
  });

  test('lỗi máy chủ giữ nguyên câu báo', () async {
    server.fail('POST /nt/projects', 400, error('Cần tên dự án.'));
    await expectLater(
      repo.createProject(const NtProjectInput(name: '')),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          'Cần tên dự án.',
        ),
      ),
    );
  });
}
