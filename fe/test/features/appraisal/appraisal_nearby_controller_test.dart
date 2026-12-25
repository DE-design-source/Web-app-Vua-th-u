import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_controller.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_format.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_appraisal_repository.dart';

const LocationResult _here = LocationResult.ok(
  DevicePosition(lat: 16.05, lng: 108.2, accuracy: 7.6),
);

/// Vị trí giả đổi được kết quả giữa các lần gọi, đếm lần mở Cài đặt.
class _Location implements LocationService {
  _Location(this.result);

  LocationResult result;
  int settingsOpened = 0;

  @override
  Future<LocationResult> current() async => result;

  @override
  Future<DevicePosition?> currentIfGranted() async => result.position;

  @override
  Future<LocationProblem?> status() async => result.problem;

  @override
  Future<void> openSettings() async => settingsOpened++;
}

AppraisalNearbyController _controller(
  FakeAppraisalRepository repo, [
  LocationResult result = _here,
]) {
  final controller = AppraisalNearbyController(repo, _Location(result));
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  test('khoảng cách: mét dưới 1000, km một số lẻ, bỏ ",0"', () {
    expect(formatNearbyDistance(320), '320 m');
    expect(formatNearbyDistance(999), '999 m');
    expect(formatNearbyDistance(1000), '1 km');
    expect(formatNearbyDistance(1260), '1,3 km');
    expect(formatNearbyDistance(1960), '2 km');
    expect(formatNearbyDistance(5000), '5 km');
    expect(nearbyRadii.map(formatNearbyDistance), [
      '500 m',
      '1 km',
      '2 km',
      '5 km',
    ]);
  });

  test('định vị rồi quét trong 1 km: gần nhất trước, có khoảng cách', () async {
    final repo = FakeAppraisalRepository();
    final controller = _controller(repo);
    expect(controller.phase, NearbyPhase.start);
    expect(controller.radius, 1000);

    final locating = controller.locate();
    expect(controller.phase, NearbyPhase.locating);
    await locating;
    expect(controller.phase, NearbyPhase.located);
    expect(controller.position?.accuracy, 7.6);
    expect(repo.nearbyCalls, isEmpty);

    final scanning = controller.scan();
    expect(controller.phase, NearbyPhase.scanning);
    await scanning;
    expect(controller.phase, NearbyPhase.scanned);
    expect(controller.hasScanned, isTrue);
    expect(controller.items.map((p) => p.id), [1]);
    expect(controller.distanceTo(controller.items.single), 320);
    expect(repo.nearbyCalls.single, (
      16.05,
      108.2,
      1000,
      AppraisalScoreFilter.all,
    ));
  });

  test(
    'đổi bán kính: trước khi quét chỉ đổi chữ, sau khi quét thì quét lại',
    () async {
      final repo = FakeAppraisalRepository();
      final controller = _controller(repo);
      await controller.locate();

      await controller.setRadius(500);
      expect(controller.radiusLabel, '500 m');
      expect(repo.nearbyCalls, isEmpty);

      await controller.scan();
      await controller.setRadius(2000);
      expect(repo.nearbyCalls.map((c) => c.$3), [500, 2000]);
      expect(controller.items.map((p) => p.id), [1, 2, 3]);

      await controller.setRadius(2000);
      expect(repo.nearbyCalls, hasLength(2));
    },
  );

  test('đổi lọc sau khi quét: quét lại với lọc', () async {
    final repo = FakeAppraisalRepository()..scored = {2};
    final controller = _controller(repo);
    await controller.locate();
    await controller.setRadius(5000);
    await controller.scan();

    await controller.setFilter(AppraisalScoreFilter.done);
    expect(repo.nearbyCalls.last.$4, AppraisalScoreFilter.done);
    expect(controller.items.map((p) => p.id), [2]);

    await controller.setFilter(AppraisalScoreFilter.todo);
    expect(controller.items.map((p) => p.id), [1, 3]);
  });

  test(
    'không có công trình trong bán kính: danh sách rỗng, không lỗi',
    () async {
      final repo = FakeAppraisalRepository()..nearbyDists = const [3000];
      final controller = _controller(repo);
      await controller.locate();
      await controller.scan();

      expect(controller.phase, NearbyPhase.scanned);
      expect(controller.items, isEmpty);
      expect(controller.error, isEmpty);
    },
  );

  test('lỗi máy chủ khi quét: báo lỗi, quét lại được', () async {
    final repo = FakeAppraisalRepository()
      ..nextError = const ApiException('Mất kết nối.', status: 0);
    final controller = _controller(repo);
    await controller.locate();
    await controller.scan();
    expect(controller.error, 'Mất kết nối.');
    expect(controller.items, isEmpty);

    await controller.scan();
    expect(controller.error, isEmpty);
    expect(controller.items, hasLength(1));
  });

  test(
    'chưa cho phép vị trí: thẻ Chưa bật định vị, Mở Cài đặt, Để sau',
    () async {
      final location = _Location(
        const LocationResult.failed(LocationProblem.deniedForever),
      );
      final repo = FakeAppraisalRepository();
      final controller = AppraisalNearbyController(repo, location);
      addTearDown(controller.dispose);

      await controller.locate();
      expect(controller.phase, NearbyPhase.denied);
      expect(controller.position, isNull);
      await controller.scan();
      expect(repo.nearbyCalls, isEmpty);

      await controller.openSettings();
      expect(location.settingsOpened, 1);

      controller.dismissDenied();
      expect(controller.phase, NearbyPhase.start);

      location.result = _here;
      await controller.locate();
      expect(controller.phase, NearbyPhase.located);
    },
  );

  test(
    'chọn công trình, lưu phiếu thì gắn Đã chấm; lọc Chưa chấm thì bỏ',
    () async {
      final repo = FakeAppraisalRepository();
      final controller = _controller(repo);
      await controller.locate();
      await controller.setRadius(5000);
      await controller.scan();

      controller.select(2);
      expect(controller.selected?.id, 2);
      controller.markAppraised(2);
      expect(controller.selected?.isAppraised, isTrue);

      await controller.setFilter(AppraisalScoreFilter.todo);
      controller.select(1);
      controller.markAppraised(1);
      expect(controller.items.map((p) => p.id), [2, 3]);
      expect(controller.selected, isNull);
    },
  );
}
