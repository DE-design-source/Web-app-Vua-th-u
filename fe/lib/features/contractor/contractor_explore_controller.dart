import 'dart:async';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Màn Khám phá: tin thi công gần đây của các nhà thầu, hoặc bản đồ dự án của tôi.
class ContractorExploreController extends ChangeNotifier {
  ContractorExploreController(
    this._repo,
    this._location, {
    this.debounce = const Duration(milliseconds: 400),
    this.showMap = false,
    this.guest = false,
  });

  final ContractorRepository _repo;
  final LocationService _location;
  final Duration debounce;

  /// Khách chưa đăng nhập: tin công khai, không có bản đồ dự án của tôi.
  final bool guest;
  Timer? _timer;
  bool _disposed = false;
  int _request = 0;
  int _mapRequest = 0;
  bool _locating = false;

  List<NtExploreItem> items = const [];
  String filter = 'all';
  String query = '';
  bool isLoading = false;
  bool hasLoaded = false;
  String error = '';
  DevicePosition? position;

  /// Đang xem "Bản đồ" thay cho "Tin mới".
  bool showMap;
  List<NtProject> projects = const [];
  bool mapLoading = false;
  bool mapLoaded = false;
  String mapError = '';

  /// Dự án đã có toạ độ, hiện trên bản đồ.
  List<NtProject> get located => [
    for (final p in projects)
      if (p.hasLocation) p,
  ];

  /// Đang lọc hoặc tìm: danh sách rỗng là "không tìm thấy", không phải "chưa có".
  bool get isFiltered => filter != 'all' || query.trim().isNotEmpty;

  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    error = '';
    _notify();
    try {
      // Chỉ "Gần tôi" mới hỏi quyền và chờ GPS. Lọc khác chờ GPS (đã cho phép) tối đa [_gpsWait]
      // rồi tải luôn, không chờ tới 8 giây; GPS về sau thì tải lại để thẻ có khoảng cách.
      if (filter == 'near') {
        position ??= (await _location.current()).position;
      } else if (position == null && !_locating) {
        _locating = true;
        final fix = _location.currentIfGranted().whenComplete(
          () => _locating = false,
        );
        position = await fix.timeout(
          _gpsWait,
          onTimeout: () {
            unawaited(fix.then(_onLateFix));
            return null;
          },
        );
      }
      final pos = position;
      if (filter == 'near' && pos == null) {
        throw const ApiException('Bật quyền vị trí để xem nhà thầu gần bạn.');
      }
      final result = await _repo.explore(
        query: query.trim(),
        filter: filter,
        lat: pos?.lat,
        lng: pos?.lng,
        public: guest,
      );
      if (request != _request) return;
      items = result;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    isLoading = false;
    hasLoaded = true;
    _notify();
  }

  static const Duration _gpsWait = Duration(milliseconds: 1500);

  Future<void> _onLateFix(DevicePosition? found) async {
    if (found == null || position != null || _disposed) return;
    position = found;
    await load();
  }

  /// Tải dự án của tôi cho bản đồ.
  Future<void> loadMap() async {
    final request = ++_mapRequest;
    mapLoading = true;
    mapError = '';
    _notify();
    try {
      final result = await _repo.projects();
      if (request != _mapRequest) return;
      projects = result;
      mapLoaded = true;
    } on ApiException catch (e) {
      if (request != _mapRequest) return;
      mapError = e.message;
    }
    mapLoading = false;
    _notify();
  }

  /// Chuyển "Tin mới" / "Bản đồ"; lần đầu mở bản đồ thì tải dự án.
  void setMap(bool value) {
    if (showMap == value) return;
    showMap = value;
    _notify();
    if (value && !mapLoaded && !mapLoading) unawaited(loadMap());
  }

  /// Tải lại tin mới, và bản đồ nếu đã mở.
  Future<void> refresh() async {
    _timer?.cancel();
    await Future.wait([load(), if (showMap || mapLoaded) loadMap()]);
  }

  void setFilter(String value) {
    if (filter == value) return;
    filter = value;
    // Bỏ danh sách của lọc cũ: lỗi (vd "Gần tôi" chưa cho vị trí) không hiện kèm tin chưa lọc.
    items = const [];
    _timer?.cancel();
    unawaited(load());
  }

  /// Gõ ô tìm: chờ ngừng gõ rồi mới tải.
  void search(String value) {
    query = value;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(load()));
  }

  /// Bấm tìm hoặc xoá ô tìm: tải ngay.
  Future<void> submit(String value) {
    query = value;
    _timer?.cancel();
    return load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
