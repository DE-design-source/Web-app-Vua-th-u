import 'dart:async';

import 'package:buildmap/core/device/capture_location.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

class _Location extends FakeLocationService {
  Future<LocationResult> Function() next = () async => _at(16);
  int calls = 0;

  @override
  Future<LocationResult> current() {
    calls++;
    return next();
  }
}

LocationResult _at(double lat) =>
    LocationResult.ok(DevicePosition(lat: lat, lng: 108, accuracy: 5));

class _Keeper extends ChangeNotifier with CaptureLocation {
  _Keeper(this.locationService);

  @override
  final _Location locationService;
  Future<String> Function(double lat) reply = (lat) async => 'Địa chỉ $lat';

  @override
  Future<String> geocode(double lat, double lng) => reply(lat);
}

void main() {
  late _Location gps;
  late _Keeper keeper;
  late DateTime clock;

  setUp(() {
    gps = _Location();
    clock = DateTime(2026, 12, 14, 8);
    keeper = _Keeper(gps)..now = () => clock;
    addTearDown(keeper.dispose);
  });

  void later(Duration d) => clock = clock.add(d);

  test(
    'trước lúc chụp: còn mới thì không lấy lại, quá 2 phút thì lấy',
    () async {
      await keeper.locate();
      later(const Duration(minutes: 1));
      await keeper.ensureFresh();
      expect(gps.calls, 1);

      later(const Duration(minutes: 2));
      gps.next = () async => _at(17);
      await keeper.ensureFresh();
      expect(gps.calls, 2);
      expect(keeper.place, (
        position: keeper.location?.position,
        address: 'Địa chỉ 17.0',
      ));
    },
  );

  test('sang nơi khác mà chưa đổi được địa chỉ: bỏ địa chỉ cũ ngay', () async {
    await keeper.locate();
    final asked = Completer<String>();
    keeper.reply = (_) => asked.future;
    gps.next = () async => _at(17);
    final moving = keeper.locate();
    await pumpEventQueue();
    expect(keeper.location?.position?.lat, 17);
    expect(keeper.address, isEmpty);
    asked.completeError(const ApiException.timeout());
    await moving;
    expect(keeper.address, isEmpty);
  });

  test('vẫn chỗ cũ mà đổi địa chỉ lỗi: giữ địa chỉ đang có', () async {
    await keeper.locate();
    keeper.reply = (_) async => throw const ApiException.timeout();
    gps.next = () async => _at(16.0001);
    await keeper.locate();
    expect(keeper.address, 'Địa chỉ 16.0');
  });

  testWidgets('GPS chậm: chờ tối đa 3 giây, ảnh sau không phải chờ lại', (
    tester,
  ) async {
    await keeper.locate();
    later(const Duration(minutes: 3));
    gps.next = () => Completer<LocationResult>().future;

    var done = 0;
    keeper.ensureFresh().then((_) => done++).ignore();
    await tester.pump(const Duration(seconds: 2));
    expect(done, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(done, 1);
    expect(keeper.location?.position?.lat, 16);

    keeper.ensureFresh().then((_) => done++).ignore();
    await tester.pump();
    expect(done, 2);
  });

  test('lấy hụt: còn dùng vị trí gần nhất, quá 15 phút thì bỏ', () async {
    await keeper.locate();
    gps.next = () async =>
        const LocationResult.failed(LocationProblem.unavailable);
    later(const Duration(minutes: 5));
    await keeper.ensureFresh();
    expect(keeper.hasPosition, isTrue);

    later(const Duration(minutes: 11));
    await keeper.ensureFresh();
    expect(keeper.hasPosition, isFalse);
    expect(keeper.address, isEmpty);
  });
}
