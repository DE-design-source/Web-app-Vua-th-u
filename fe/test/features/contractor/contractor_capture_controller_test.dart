import 'dart:async';
import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_client.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/gallery_saver.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';
import 'contractor_json.dart';
import 'fake_contractor_repository.dart';
import 'fake_contractor_settings_store.dart';
import 'fake_gallery_saver.dart';

ContractorCaptureController _controller(
  FakeContractorRepository repo, {
  int? projectId,
  NtSite? site,
  LocationService location = const FakeLocationService(),
  FakeContractorSettingsStore? settings,
  FakeGallerySaver? gallery,
}) => ContractorCaptureController(
  repository: repo,
  location: location,
  settings: settings ?? FakeContractorSettingsStore(),
  gallery: gallery ?? FakeGallerySaver(),
  projectId: projectId,
  site: site,
);

final _bytes = Uint8List.fromList([1, 2, 3]);
final _at = DateTime.utc(2026, 12, 5, 2, 30);

void main() {
  test('tải hồ sơ: in tên thương hiệu, cỡ vừa, có nhãn xác minh', () async {
    final repo = FakeContractorRepository();
    final c = _controller(repo);
    await c.load();
    expect(c.brand, 'Hùng Phát');
    expect(c.brandScale, 1.0);
    expect(c.stampBrand.badge, isTrue);
    expect(c.logo, isNull);
    expect(repo.calls, ['home']);
  });

  test(
    'chưa đặt thương hiệu thì in tên công ty; có logo thì tải logo',
    () async {
      final repo = FakeContractorRepository()
        ..homeData = NtHome.fromJson({
          ...ntHomeJson(),
          'profile': {...ntProfileJson(hasLogo: true), 'brand': ''},
        })
        ..logoData = Uint8List.fromList([9, 9]);
      final c = _controller(repo);
      await c.load();
      expect(c.brand, 'Công Ty TNHH Xây Dựng Hùng Phát');
      expect(c.logo, [9, 9]);
      expect(repo.calls, ['home', 'logoBytes']);
    },
  );

  test('chưa có thương hiệu, tên công ty thì in tên người dùng', () async {
    final repo = FakeContractorRepository()
      ..homeData = NtHome.fromJson({
        ...ntHomeJson(),
        'profile': {...ntProfileJson(), 'brand': ' ', 'company': ''},
      });
    final c = _controller(repo);
    await c.load();
    expect(c.brand, 'Trần Hùng');
    expect(c.stampBrand.name, 'Trần Hùng');
  });

  test('đọc cài đặt lưới căn khung khi mở máy ảnh', () async {
    final off = _controller(FakeContractorRepository());
    await off.load();
    expect(off.grid, isFalse);
    final on = _controller(
      FakeContractorRepository(),
      settings: FakeContractorSettingsStore()..grid = true,
    );
    await on.load();
    expect(on.grid, isTrue);
  });

  test('lỗi tải hồ sơ vẫn giữ lưới căn khung đã bật', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    final c = _controller(
      repo,
      settings: FakeContractorSettingsStore()..grid = true,
    );
    await c.load();
    expect(c.grid, isTrue);
  });

  test('có sẵn mã dự án thì lấy tên dự án từ trang chủ', () async {
    final c = _controller(FakeContractorRepository(), projectId: 5);
    expect(c.projectId, 5);
    await c.load();
    expect(c.project?.name, 'Nhà phố Hải Châu');
  });

  test('lỗi tải hồ sơ thì vẫn chụp được, tên trống', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    final c = _controller(repo);
    await c.load();
    expect(c.brand, '');
  });

  test('lấy vị trí rồi đổi ra địa chỉ; ảnh chụp giữ vị trí lúc chụp', () async {
    final c = _controller(FakeContractorRepository());
    await c.locate();
    expect(c.hasPosition, isTrue);
    expect(c.address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
    expect(c.addShot('a.png', _bytes, _at), '');
    expect(c.shots.single.lat, 16.05);
    expect(c.shots.single.address, '12 Lê Lợi, Hải Châu, Đà Nẵng');
  });

  test('tối đa 30 ảnh và 5 video mỗi nhật ký', () {
    final c = _controller(FakeContractorRepository());
    for (var i = 0; i < ContractorCaptureController.maxPhotos; i++) {
      c.addShot('$i.png', _bytes, _at);
    }
    expect(c.addShot('x.png', _bytes, _at), 'Mỗi nhật ký tối đa 30 ảnh.');
    for (var i = 0; i < ContractorCaptureController.maxVideos; i++) {
      c.addVideo(UploadFile(name: '$i.mp4', bytes: _bytes));
    }
    expect(
      c.addVideo(UploadFile(name: 'x.mp4', bytes: _bytes)),
      'Tối đa 5 video.',
    );
    expect(c.mediaLabel, '30 ảnh + 5 video');
  });

  test('chưa chụp thì không tải; chưa chọn dự án thì nhắc chọn', () async {
    final repo = FakeContractorRepository();
    final c = _controller(repo);
    expect(await c.upload(''), isNull);
    expect(c.error, startsWith('Chụp ít nhất 1 ảnh'));
    c.addShot('a.png', _bytes, _at);
    expect(await c.upload(''), isNull);
    expect(c.error, 'Chọn dự án cho nhật ký này rồi bấm Tải lên.');
    expect(repo.calls, isEmpty);
  });

  test('tải nhật ký: ghép hạng mục + ghi chú, giờ và vị trí ảnh đầu', () async {
    final repo = FakeContractorRepository();
    final c = _controller(repo, projectId: 5);
    await c.locate();
    c
      ..addShot('a.png', _bytes, _at)
      ..addVideo(UploadFile(name: 'clip.mp4', bytes: _bytes))
      ..toggleCategory('Cốt thép')
      ..toggleCategory('Cốp pha');
    final result = await c.upload(' Lắp cốp pha cột tầng 2 ');
    expect(result?.logId, 70);
    // ảnh trước (tạo nhật ký), video gửi riêng vào nhật ký đó
    expect(repo.calls, containsAllInOrder(['addLog 5 1', 'addLog 5 1 log 70']));
    expect(repo.logNotes.first, 'Cốp pha, Cốt thép. Lắp cốp pha cột tầng 2');
    expect(repo.logMetas.first.toJson(), {
      't': '2026-12-05 09:30',
      'lat': 16.05,
      'lng': 108.2,
      'addr': '12 Lê Lợi, Hải Châu, Đà Nẵng',
    });
    expect(
      [for (final u in repo.uploads) u.map((f) => f.name).join()],
      ['nhat-ky-1.jpg', 'clip.mp4'],
    );
    expect(result?.photos, 4);
    expect(c.hasMedia, isFalse);
  });

  test(
    'video lỗi giữa chừng: ảnh đã lưu, lần sau chỉ gửi video còn lại',
    () async {
      final repo = FakeContractorRepository();
      final c = _controller(repo, projectId: 5)
        ..addShot('a.jpg', _bytes, _at)
        ..addVideo(UploadFile(name: 'v1.mp4', bytes: _bytes))
        ..addVideo(UploadFile(name: 'v2.mp4', bytes: _bytes));
      var calls = 0;
      repo.onCall = (name) {
        if (name.startsWith('addLog') && ++calls == 3) {
          throw const ApiException('Mất mạng.');
        }
      };
      expect(await c.upload(''), isNull);
      expect(c.shots, isEmpty);
      expect(c.videos.map((v) => v.name), ['v2.mp4']);
      expect(c.error, contains('còn 1 video chưa gửi'));
      repo.onCall = null;
      final result = await c.upload('');
      expect(result?.logId, 70);
      expect(repo.calls.where((x) => x.startsWith('addLog')), [
        'addLog 5 1',
        'addLog 5 1 log 70',
        'addLog 5 1 log 70',
        'addLog 5 1 log 70',
      ]);
      expect(c.hasMedia, isFalse);
    },
  );

  test('công trình ghi nhận: chỉ nhận thành dự án lúc gửi nhật ký', () async {
    final repo = FakeContractorRepository();
    final site = NtSite.fromJson(ntSiteJson());
    final c = _controller(repo, site: site);
    await c.load();
    c.addShot('a.jpg', _bytes, _at);
    expect(repo.calls.where((x) => x.startsWith('claimSite')), isEmpty);
    expect(c.needsProject, isFalse);
    expect(c.targetName, site.name);
    final result = await c.upload('');
    expect(result, isNotNull);
    expect(repo.calls, containsAllInOrder(['claimSite 88', 'addLog 5 1']));
    expect(c.projectId, 5);
  });

  test('chưa tải xong tên / logo thì khoá chụp, quá hạn thì mở', () async {
    final gate = Completer<void>();
    final repo = FakeContractorRepository()..gate = gate.future;
    final c = ContractorCaptureController(
      repository: repo,
      location: const FakeLocationService(),
      settings: FakeContractorSettingsStore(),
      gallery: FakeGallerySaver(),
      brandWait: const Duration(milliseconds: 20),
    );
    addTearDown(c.dispose);
    expect(c.brandLoading, isTrue);
    final loading = c.load();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(c.brandLoading, isFalse);
    gate.complete();
    await loading;
    expect(c.brand, 'Hùng Phát');
  });

  test('tên chỉ là SĐT (cá nhân "Để sau") thì không in lên ảnh', () async {
    final json = {
      ...ntHomeJson(),
      'profile': {...ntProfileJson(), 'brand': '', 'company': ''},
    };
    if (json['user'] case final Map<String, Object?> user) {
      user['name'] = '0905000111';
    }
    final repo = FakeContractorRepository()..homeData = NtHome.fromJson(json);
    final c = _controller(repo);
    await c.load();
    expect(c.brand, '');
    expect(c.brandLoading, isFalse);
  });

  test('tải lỗi thì giữ ảnh, báo thử lại', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng.');
    final c = _controller(repo, projectId: 5)..addShot('a.png', _bytes, _at);
    expect(await c.upload(''), isNull);
    expect(c.shots, hasLength(1));
    expect(
      c.error,
      'Mất mạng. Ảnh, video vẫn còn đây, bấm Tải lên để thử lại.',
    );
    expect(c.uploading, isFalse);
  });

  group('lưu ảnh vào máy', () {
    final on = FakeContractorSettingsStore()..saveToDevice = true;
    final second = Uint8List.fromList([4, 5]);

    Future<ContractorCaptureController> ready(
      FakeContractorRepository repo,
      FakeGallerySaver gallery, {
      FakeContractorSettingsStore? settings,
    }) async {
      final c = _controller(
        repo,
        projectId: 5,
        settings: settings ?? on,
        gallery: gallery,
      );
      await c.load();
      c
        ..addShot('a.png', _bytes, _at)
        ..addShot('b.png', second, _at);
      return c;
    }

    test('bật thì lưu từng ảnh vào thư viện rồi tải lên', () async {
      final repo = FakeContractorRepository();
      final gallery = FakeGallerySaver();
      final c = await ready(repo, gallery);
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved.map((s) => s.bytes), [_bytes, second]);
      expect(gallery.saved.first.name, startsWith('vuathau-'));
      expect(repo.calls, contains('addLog 5 2'));
      expect(c.saveError, '');
    });

    test('chụp xong lưu ngay vào máy, tải lên không lưu lại lần nữa', () async {
      final gallery = FakeGallerySaver();
      final c = _controller(
        FakeContractorRepository(),
        projectId: 5,
        settings: on,
        gallery: gallery,
      );
      await c.load();
      c.addShot('a.png', _bytes, _at);
      expect(await c.saveShots(), '');
      expect(gallery.saved.map((s) => s.bytes), [_bytes]);
      c.addShot('b.png', second, _at);
      expect(await c.saveShots(), '');
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved.map((s) => s.bytes), [_bytes, second]);
    });

    test('lưu lúc chụp lỗi: báo lý do, lúc tải lên thử lại', () async {
      final gallery = FakeGallerySaver()
        ..error = const GallerySaveException('máy hết dung lượng.');
      final c = _controller(
        FakeContractorRepository(),
        projectId: 5,
        settings: on,
        gallery: gallery,
      );
      await c.load();
      c.addShot('a.png', _bytes, _at);
      expect(
        await c.saveShots(),
        'Chưa lưu được ảnh vào máy: máy hết dung lượng.',
      );
      gallery.error = null;
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved.map((s) => s.bytes), [_bytes]);
    });

    test('tắt thì không lưu ảnh vào máy', () async {
      final gallery = FakeGallerySaver();
      final c = await ready(
        FakeContractorRepository(),
        gallery,
        settings: FakeContractorSettingsStore(),
      );
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved, isEmpty);
    });

    test('máy không có thư viện ảnh (web) thì bỏ qua', () async {
      final gallery = FakeGallerySaver(isSupported: false);
      final c = await ready(FakeContractorRepository(), gallery);
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved, isEmpty);
    });

    test('lưu lỗi vẫn tải lên và báo một câu', () async {
      final repo = FakeContractorRepository();
      final gallery = FakeGallerySaver()
        ..error = const GallerySaveException('máy hết dung lượng.');
      final c = await ready(repo, gallery);
      expect(await c.upload(''), isNotNull);
      expect(repo.calls, contains('addLog 5 2'));
      expect(c.saveError, 'Chưa lưu được ảnh vào máy: máy hết dung lượng.');
      expect(c.error, '');
    });

    test('tải lỗi rồi thử lại không lưu trùng ảnh', () async {
      final repo = FakeContractorRepository();
      final gallery = FakeGallerySaver();
      final c = await ready(repo, gallery);
      repo.nextError = const ApiException('Mất mạng.');
      expect(await c.upload(''), isNull);
      expect(gallery.saved, hasLength(2));
      expect(await c.upload(''), isNotNull);
      expect(gallery.saved, hasLength(2));
    });
  });

  test('chọn dự án: khoảng cách từ chỗ chụp tới công trình', () async {
    final repo = FakeContractorRepository();
    final c = _controller(repo);
    await c.locate();
    expect(c.distance, isNull);
    final projects = await c.loadProjects();
    c.selectProject(projects!.single);
    expect(c.projectId, 5);
    expect(c.distance, closeTo(2410, 60));
  });

  test('lỗi tải danh sách dự án thì báo lỗi, trả về null', () async {
    final repo = FakeContractorRepository()
      ..nextError = const ApiException('Mất mạng');
    final c = _controller(repo);
    expect(await c.loadProjects(), isNull);
    expect(c.error, 'Mất mạng');
  });

  test('chỉ có video thì giờ là lúc tải, vị trí hiện tại', () async {
    final c = _controller(FakeContractorRepository());
    await c.locate();
    final NtLogMeta meta = c.meta;
    expect(meta.lat, 16.05);
    expect(DateTime.now().toUtc().difference(meta.takenAt).inMinutes, 0);
  });
}
