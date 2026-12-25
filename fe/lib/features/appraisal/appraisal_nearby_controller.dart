import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/appraisal/appraisal_nearby_format.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter/foundation.dart';

/// Các bước của màn quét quanh tôi.
enum NearbyPhase {
  /// Chưa định vị: thẻ "Tìm công trình quanh bạn".
  start,
  locating,

  /// Định vị tắt hoặc bị từ chối: thẻ "Chưa bật định vị".
  denied,

  /// Đã có vị trí, chưa quét.
  located,
  scanning,

  /// Đã quét xong (có thể rỗng); [AppraisalNearbyController.error] khác rỗng khi lỗi.
  scanned,
}

/// Quét công trình quanh vị trí đang đứng: định vị, chọn bán kính, quét, lọc theo phiếu.
class AppraisalNearbyController extends ChangeNotifier {
  AppraisalNearbyController(this._repository, this._location);

  final AppraisalRepository _repository;
  final LocationService _location;
  bool _disposed = false;
  int _request = 0;

  NearbyPhase phase = NearbyPhase.start;
  DevicePosition? position;
  int radius = nearbyDefaultRadius;
  AppraisalScoreFilter filter = AppraisalScoreFilter.all;
  List<AppraisalProjectModel> items = const [];
  String error = '';
  int? selectedId;

  /// Đã quét ít nhất một lần: đổi bán kính, đổi lọc thì quét lại.
  bool hasScanned = false;

  String get radiusLabel => formatNearbyDistance(radius);

  AppraisalProjectModel? get selected {
    final id = selectedId;
    if (id == null) return null;
    for (final p in items) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Khoảng cách tới [project] (mét): máy chủ gửi `dist`, thiếu thì tự tính từ toạ độ.
  int? distanceTo(AppraisalProjectModel project) {
    if (project.dist case final d?) return d;
    final me = position;
    final lat = project.lat;
    final lng = project.lng;
    if (me == null || lat == null || lng == null) return null;
    return distanceMeters(me.lat, me.lng, lat, lng).round();
  }

  Future<void> locate() async {
    if (phase == NearbyPhase.locating || phase == NearbyPhase.scanning) return;
    phase = NearbyPhase.locating;
    _notify();
    final result = await _location.current();
    final p = result.position;
    if (p == null) {
      phase = NearbyPhase.denied;
    } else {
      position = p;
      phase = hasScanned ? NearbyPhase.scanned : NearbyPhase.located;
    }
    _notify();
    if (p != null && hasScanned) await scan();
  }

  /// "Để sau": về thẻ ban đầu.
  void dismissDenied() {
    if (phase != NearbyPhase.denied) return;
    phase = NearbyPhase.start;
    _notify();
  }

  Future<void> openSettings() => _location.openSettings();

  Future<void> setRadius(int value) async {
    if (value == radius) return;
    radius = value;
    _notify();
    if (hasScanned) await scan();
  }

  Future<void> setFilter(AppraisalScoreFilter value) async {
    if (value == filter) return;
    filter = value;
    _notify();
    if (hasScanned) await scan();
  }

  Future<void> scan() async {
    final me = position;
    if (me == null) return;
    final request = ++_request;
    phase = NearbyPhase.scanning;
    selectedId = null;
    error = '';
    _notify();
    try {
      final page = await _repository.nearby(
        lat: me.lat,
        lng: me.lng,
        radius: radius,
        filter: filter,
      );
      if (request != _request) return;
      items = page.items;
    } on ApiException catch (e) {
      if (request != _request) return;
      items = const [];
      error = e.message;
    }
    hasScanned = true;
    phase = NearbyPhase.scanned;
    _notify();
  }

  void select(int? id) {
    if (id == selectedId) return;
    selectedId = id;
    _notify();
  }

  /// Vừa lưu phiếu ở trang chấm: gắn "Đã chấm"; đang lọc "Chưa chấm" thì bỏ khỏi danh sách.
  void markAppraised(int id) {
    final index = items.indexWhere((p) => p.id == id);
    if (index < 0 || items[index].isAppraised) return;
    if (filter == AppraisalScoreFilter.todo) {
      items = [...items]..removeAt(index);
      if (selectedId == id) selectedId = null;
    } else {
      items = [...items]..[index] = items[index].appraised();
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
