import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

Position _position(double lat, double lng) => Position(
  latitude: lat,
  longitude: lng,
  timestamp: DateTime.utc(2026, 12, 5),
  accuracy: 10,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator({this.lastKnown, this.lastKnownError});

  final Position? lastKnown;
  final Object? lastKnownError;
  int lastKnownCalls = 0;
  int currentCalls = 0;
  int settingsCalls = 0;
  int locationSettingsCalls = 0;
  bool enabled = true;

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    settingsCalls++;
    return true;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async {
    lastKnownCalls++;
    final error = lastKnownError;
    if (error != null) throw error;
    return lastKnown;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    currentCalls++;
    return _position(10.77, 106.7);
  }
}

void main() {
  late GeolocatorPlatform original;

  setUp(() => original = GeolocatorPlatform.instance);
  tearDown(() => GeolocatorPlatform.instance = original);

  test('GPS của máy tắt: mở cài đặt định vị, không mở quyền app', () async {
    final fake = _FakeGeolocator()..enabled = false;
    GeolocatorPlatform.instance = fake;
    await const DeviceLocationService(isWeb: false).openSettings();
    expect(fake.locationSettingsCalls, 1);
    expect(fake.settingsCalls, 0);
  });

  test('vị trí gần nhất ném UnsupportedError thì vẫn lấy vị trí mới', () async {
    final fake = _FakeGeolocator(
      lastKnownError: UnsupportedError('web không hỗ trợ'),
    );
    GeolocatorPlatform.instance = fake;

    final p = await const DeviceLocationService(isWeb: false)
        .currentIfGranted();

    expect(p?.lat, 10.77);
    expect(p?.lng, 106.7);
    expect(fake.currentCalls, 1);
  });

  test('trên web không hỏi vị trí gần nhất mà lấy vị trí mới', () async {
    final fake = _FakeGeolocator(lastKnown: _position(21.0, 105.8));
    GeolocatorPlatform.instance = fake;

    final p = await const DeviceLocationService(isWeb: true).currentIfGranted();

    expect(fake.lastKnownCalls, 0);
    expect(fake.currentCalls, 1);
    expect(p?.lat, 10.77);
  });

  test('có vị trí gần nhất thì dùng luôn, không lấy vị trí mới', () async {
    final fake = _FakeGeolocator(lastKnown: _position(21.0, 105.8));
    GeolocatorPlatform.instance = fake;

    final p = await const DeviceLocationService(isWeb: false)
        .currentIfGranted();

    expect(p?.lat, 21.0);
    expect(fake.currentCalls, 0);
  });

  test(
    'web không mở Cài đặt (tránh UnsupportedError), máy thật thì mở',
    () async {
      final fake = _FakeGeolocator();
      GeolocatorPlatform.instance = fake;

      const web = DeviceLocationService(isWeb: true);
      await web.openSettings();
      expect(web.canOpenSettings, isFalse);
      expect(fake.settingsCalls, 0);

      const device = DeviceLocationService(isWeb: false);
      await device.openSettings();
      expect(device.canOpenSettings, isTrue);
      expect(fake.settingsCalls, 1);
    },
  );

  test(
    'hộp hỏi quyền vị trí bị bỏ ngỏ: hết giờ thì coi như chưa cho phép',
    () async {
      final asked = askLocationPermission(
        () => Completer<LocationPermission>().future,
        timeout: const Duration(milliseconds: 10),
      );
      expect(await asked, LocationPermission.denied);
    },
  );

  test('người dùng trả lời kịp thì giữ câu trả lời', () async {
    final asked = askLocationPermission(
      () async => LocationPermission.whileInUse,
    );
    expect(await asked, LocationPermission.whileInUse);
  });
}
