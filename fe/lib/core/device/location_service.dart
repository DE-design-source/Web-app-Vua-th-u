import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DevicePosition {
  const DevicePosition({
    required this.lat,
    required this.lng,
    required this.accuracy,
  });

  final double lat;
  final double lng;
  final double accuracy;
}

enum LocationProblem { off, denied, deniedForever, unavailable }

/// Bản web (iPhone Safari) không mở được Cài đặt của máy: hướng dẫn người dùng tự mở.
const String locationWebSettingsHint =
    'Trên iPhone: mở Cài đặt > Quyền riêng tư & Bảo mật > Dịch vụ định vị > '
    'Trang web Safari, chọn Khi dùng ứng dụng, rồi tải lại trang.';

class LocationResult {
  const LocationResult.ok(DevicePosition this.position) : problem = null;
  const LocationResult.failed(LocationProblem this.problem) : position = null;

  final DevicePosition? position;
  final LocationProblem? problem;

  String get message => switch (problem) {
    null => '',
    LocationProblem.off => 'Vị trí đang tắt. Bật định vị để ảnh được tính.',
    LocationProblem.denied =>
      'Chưa cho phép vị trí. Ảnh cần vị trí để được tính.',
    LocationProblem.deniedForever =>
      'Vị trí đang bị chặn. Mở Cài đặt của máy để cho phép.',
    LocationProblem.unavailable =>
      'Chưa lấy được vị trí, thử lại sau vài giây.',
  };
}

/// Hỏi quyền vị trí; người dùng bỏ ngỏ hộp hỏi (web hay gặp) quá [timeout]
/// thì coi như chưa cho phép để màn hình báo "Chưa cho phép vị trí", không chờ mãi.
Future<LocationPermission> askLocationPermission(
  Future<LocationPermission> Function() request, {
  Duration timeout = const Duration(seconds: 15),
}) => request().timeout(timeout, onTimeout: () => LocationPermission.denied);

abstract interface class LocationService {
  Future<LocationResult> current();

  /// Vị trí hiện tại khi đã được cho phép; không hỏi quyền, lỗi thì null.
  Future<DevicePosition?> currentIfGranted();

  /// Định vị đang bật và đã cho phép thì null; không hỏi quyền, không lấy vị trí.
  Future<LocationProblem?> status();

  /// Mở đúng trang cài đặt của máy: GPS đang tắt thì trang định vị, còn lại thì quyền của app.
  Future<void> openSettings();
}

class DeviceLocationService implements LocationService {
  const DeviceLocationService({this.isWeb = kIsWeb});

  /// Web không có vị trí gần nhất (geolocator_web ném UnsupportedError).
  final bool isWeb;

  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationProblem.off);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await askLocationPermission(Geolocator.requestPermission);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationProblem.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failed(LocationProblem.denied);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult.ok(
        DevicePosition(lat: p.latitude, lng: p.longitude, accuracy: p.accuracy),
      );
    } on Exception {
      return const LocationResult.failed(LocationProblem.unavailable);
    }
  }

  @override
  Future<DevicePosition?> currentIfGranted() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      final p =
          await _lastKnown() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 8),
            ),
          );
      return DevicePosition(
        lat: p.latitude,
        lng: p.longitude,
        accuracy: p.accuracy,
      );
    } on Exception {
      return null;
    }
  }

  @override
  Future<LocationProblem?> status() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationProblem.off;
      }
      return switch (await Geolocator.checkPermission()) {
        LocationPermission.always || LocationPermission.whileInUse => null,
        LocationPermission.deniedForever => LocationProblem.deniedForever,
        _ => LocationProblem.denied,
      };
    } on Exception {
      return LocationProblem.unavailable;
    }
  }

  /// Vị trí gần nhất; web hoặc lỗi bất kỳ (kể cả Error) thì null để lấy vị trí mới.
  Future<Position?> _lastKnown() async {
    if (isWeb) return null;
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  /// Web không mở được Cài đặt (geolocator_web ném UnsupportedError).
  bool get canOpenSettings => !isWeb;

  @override
  Future<void> openSettings() async {
    if (isWeb) return;
    await (await Geolocator.isLocationServiceEnabled()
        ? Geolocator.openAppSettings()
        : Geolocator.openLocationSettings());
  }
}
