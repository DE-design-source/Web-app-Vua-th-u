import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Vị trí và địa chỉ gắn vào ảnh tại thời điểm chụp.
typedef CapturePlace = ({DevicePosition? position, String address});

/// Vị trí của màn chụp (CTV và nhà thầu): nhớ lúc lấy, lấy lại khi app mở lại
/// hoặc khi đã cũ để ảnh không mang vị trí của nơi trước.
mixin CaptureLocation on ChangeNotifier {
  /// Quá chừng này thì lấy lại vị trí trước khi chụp.
  static const Duration maxAge = Duration(minutes: 2);

  /// Không lấy được vị trí mới: vẫn dùng vị trí gần nhất trong chừng này, lâu hơn thì coi như chưa có.
  static const Duration fallbackAge = Duration(minutes: 15);

  /// Nút chụp chờ vị trí mới tối đa chừng này.
  static const Duration shootWait = Duration(seconds: 3);

  /// Vừa chờ hụt thì trong chừng này chụp tiếp luôn, không bắt chờ từng ảnh.
  static const Duration _waitAgain = Duration(seconds: 30);

  /// Đi xa hơn chừng này (mét) thì địa chỉ cũ không còn đúng.
  static const double movedMeters = 50;

  LocationService get locationService;

  /// Đổi toạ độ ra địa chỉ; được ném [ApiException].
  Future<String> geocode(double lat, double lng);

  /// Giờ hiện tại; test thay để giả vị trí cũ.
  @visibleForTesting
  DateTime Function() now = DateTime.now;

  LocationResult? location;

  /// Địa chỉ của [location]; in lên ảnh và gửi kèm ảnh.
  String address = '';
  bool locating = false;
  DateTime? _locatedAt;
  DateTime? _missedAt;
  bool _expired = false;
  bool _closed = false;
  Future<void>? _running;

  /// Lần hỏi GPS của [locate] đang chạy (chưa gồm đổi ra địa chỉ).
  Future<LocationResult>? _gps;

  /// Đã có GPS.
  bool get hasPosition => location?.position != null;

  CapturePlace get place => (position: location?.position, address: address);

  bool get _stale {
    final at = _locatedAt;
    return _expired || at == null || now().difference(at) > maxAge;
  }

  static double metersBetween(DevicePosition a, DevicePosition b) =>
      Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);

  /// Lấy vị trí rồi đổi ra địa chỉ; đang lấy thì chờ lần đó.
  Future<void> locate() => _running ??= _locate().whenComplete(() {
    _running = null;
  });

  Future<void> _locate() async {
    locating = true;
    _notifyLocation();
    final next = await (_gps = locationService.current());
    if (_closed) return;
    locating = false;
    if (!_accept(next)) return _notifyLocation();
    _notifyLocation();
    final p = next.position;
    if (p == null) return;
    var found = '';
    try {
      found = await geocode(p.lat, p.lng);
    } on ApiException {
      // Chưa đổi được ra địa chỉ: chưa đi xa thì địa chỉ đang có vẫn đúng.
    }
    if (found.isNotEmpty) address = found;
    _notifyLocation();
  }

  /// false khi lấy hụt mà vị trí đang có còn dùng tạm được.
  bool _accept(LocationResult next) {
    final old = location?.position;
    final p = next.position;
    if (p == null) {
      final at = _locatedAt;
      if (next.problem == LocationProblem.unavailable &&
          old != null &&
          at != null &&
          now().difference(at) <= fallbackAge) {
        return false;
      }
      address = '';
    } else {
      if (old == null || metersBetween(old, p) > movedMeters) address = '';
      _locatedAt = now();
      _expired = false;
    }
    location = next;
    return true;
  }

  /// App vừa mở lại: có thể đã sang nơi khác, hoặc vừa bật GPS, cấp quyền trong Cài đặt.
  /// Đang bị chặn quyền thì không tự bật lại hộp hỏi quyền.
  Future<void> onResumed() async {
    _expired = true;
    _missedAt = null;
    final problem = location?.problem;
    if (problem == LocationProblem.denied ||
        problem == LocationProblem.deniedForever) {
      if (await locationService.currentIfGranted() == null || _closed) return;
    }
    await locate();
  }

  /// Gọi ngay trước khi chụp: vị trí đã cũ thì lấy lại, chờ tối đa [shootWait]; vẫn chỗ cũ (còn địa chỉ)
  /// thì chỉ chờ GPS, không chờ đổi ra địa chỉ. Hết giờ thì dùng vị trí gần nhất;
  /// quá [fallbackAge] thì bỏ, không gắn vị trí nơi khác vào ảnh.
  Future<void> ensureFresh() async {
    if (!hasPosition || !_stale) return;
    final missed = _missedAt;
    if (missed != null && now().difference(missed) < _waitAgain) {
      unawaited(locate());
    } else {
      final watch = Stopwatch()..start();
      final running = locate();
      await (_gps?.then((_) {}) ?? running).timeout(
        shootWait,
        onTimeout: () {},
      );
      final left = shootWait - watch.elapsed;
      if (address.isEmpty && left > Duration.zero) {
        await running.timeout(left, onTimeout: () {});
      }
      _missedAt = _stale ? now() : null;
    }
    final at = _locatedAt;
    if (at == null || now().difference(at) <= fallbackAge) return;
    location = const LocationResult.failed(LocationProblem.unavailable);
    address = '';
    _notifyLocation();
  }

  void _notifyLocation() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
