import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Ghim vị trí công trình: kéo bản đồ cho mũi ghim giữa màn trùng công trình.
class ContractorPinController extends ChangeNotifier {
  ContractorPinController(this._repo, this._location, {LatLng? initial})
    : center = initial ?? defaultCenter,
      hasStart = initial != null,
      hasPicked = initial != null;

  /// Giữa Việt Nam, xem cả nước.
  static const LatLng defaultCenter = LatLng(16.0, 106.2);
  static const Duration debounce = Duration(milliseconds: 600);

  final ContractorRepository _repo;
  final LocationService _location;

  /// Đã có vị trí ghim trước đó (mở cận cảnh).
  final bool hasStart;

  /// Đã chọn chỗ (kéo bản đồ, tìm ra địa chỉ, vị trí của tôi) hoặc có vị trí cũ:
  /// chưa chọn thì không cho ghim ở tâm mặc định giữa Việt Nam.
  bool hasPicked;
  LatLng center;
  String address = '';
  bool locating = false;

  /// Câu lỗi mạng của lần tìm gần nhất; rỗng khi tìm được hoặc thật sự không có địa chỉ.
  String searchError = '';
  Timer? _timer;
  int _seq = 0;
  int _searchSeq = 0;
  bool _disposed = false;

  /// Có vị trí cũ thì đọc địa chỉ; không thì tìm theo địa chỉ đang nhập.
  Future<LatLng?> start(String query) async {
    if (hasStart) {
      await reverse();
      return null;
    }
    if (query.trim().isEmpty) return null;
    return (await search(query)).point;
  }

  /// Tìm toạ độ theo địa chỉ; [point] null khi không ra (người dùng tự kéo).
  /// [stale]: đã có lần tìm mới hơn, hoặc người dùng đã kéo / lấy vị trí của tôi.
  Future<({LatLng? point, bool stale})> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return (point: null, stale: false);
    final seq = ++_searchSeq;
    NtPlace? place;
    var problem = '';
    try {
      place = await _repo.searchPlace(q);
    } on ApiException catch (e) {
      problem = e.message;
    }
    if (seq != _searchSeq || _disposed) return (point: null, stale: true);
    searchError = problem;
    if (place == null) return (point: null, stale: false);
    center = LatLng(place.lat, place.lng);
    hasPicked = true;
    notifyListeners();
    unawaited(reverse());
    return (point: center, stale: false);
  }

  /// Bản đồ đổi tâm; người dùng kéo thì đọc lại địa chỉ sau khi dừng tay.
  void moved(LatLng value, {required bool byUser}) {
    center = value;
    if (!byUser) return;
    if (!hasPicked) {
      hasPicked = true;
      notifyListeners();
    }
    _searchSeq++;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(reverse()));
  }

  Future<void> reverse() async {
    final seq = ++_seq;
    String text;
    try {
      text = await _repo.geocode(center.latitude, center.longitude);
    } on ApiException {
      text = '';
    }
    if (seq != _seq || _disposed) return;
    address = text;
    notifyListeners();
  }

  /// Về vị trí của tôi; trả điểm mới hoặc câu báo khi không lấy được.
  Future<({LatLng? point, String message})> locate() async {
    if (locating) return (point: null, message: '');
    locating = true;
    notifyListeners();
    final result = await _location.current();
    if (_disposed) return (point: null, message: '');
    locating = false;
    final position = result.position;
    if (position == null) {
      notifyListeners();
      final denied =
          result.problem == LocationProblem.denied ||
          result.problem == LocationProblem.deniedForever;
      return (
        point: null,
        message: denied
            ? 'Chưa cho phép vị trí. Kéo bản đồ để ghim tay.'
            : 'Chưa lấy được vị trí. Kéo bản đồ để ghim tay.',
      );
    }
    _searchSeq++;
    center = LatLng(position.lat, position.lng);
    hasPicked = true;
    notifyListeners();
    unawaited(reverse());
    return (point: center, message: '');
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
