import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:buildmap/features/site/site_search_model.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

/// Nhóm ghim đang hiện trên bản đồ.
enum SiteFilter { all, mine, recent, stale }

/// Bán kính chọn được ở ô tìm (mét), giống app cũ.
const List<int> searchRadii = [500, 1000, 2000, 5000];

class SiteMapController extends ChangeNotifier {
  SiteMapController(this._repository, this._location, {this.guest = false});

  /// Chưa đăng nhập: chỉ xem bản đồ công khai, không có công trình của tôi.
  final bool guest;

  final SiteRepository _repository;
  final LocationService _location;
  bool _disposed = false;

  bool loading = true;
  String error = '';
  SiteMapModel? data;
  DevicePosition? me;
  SiteFilter filter = SiteFilter.all;

  bool get showMine => filter == SiteFilter.all || filter == SiteFilter.mine;
  bool get showRecent =>
      filter == SiteFilter.all || filter == SiteFilter.recent;
  bool get showStale => filter == SiteFilter.all || filter == SiteFilter.stale;

  Future<void> load() async {
    loading = data == null;
    error = '';
    _notify();
    try {
      data = await (guest ? _repository.publicSites() : _repository.sites());
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Trả về câu báo khi không lấy được vị trí; rỗng là được.
  Future<String> locate() async {
    final result = await _location.current();
    me = result.position ?? me;
    _notify();
    return result.message;
  }

  int count(SiteFilter f) {
    final d = data;
    if (d == null) return 0;
    return switch (f) {
      SiteFilter.all => d.mine.length + d.others.length,
      SiteFilter.mine => d.mine.length,
      SiteFilter.recent => d.others.where((s) => s.recent).length,
      SiteFilter.stale => d.others.where((s) => !s.recent).length,
    };
  }

  void select(SiteFilter value) {
    filter = value;
    _notify();
  }

  /// Ô tìm: kết quả của máy chủ; null khi chưa tìm.
  List<SitePlaceModel>? hits;

  /// Địa điểm đang khoanh vùng; null khi chưa chọn.
  SitePlaceModel? place;

  /// Bán kính vùng khoanh (mét), một trong [searchRadii].
  int radius = 1000;
  bool finding = false;

  /// Tìm địa điểm (từ 3 chữ); một kết quả thì chọn luôn. Trả câu báo, rỗng là được.
  Future<String> find(String query) async {
    final q = query.trim();
    if (q.length < 3 || finding) return '';
    finding = true;
    _notify();
    var message = '';
    try {
      final found = await _repository.searchPlaces(q);
      hits = found;
      place = found.length == 1 ? found.first : null;
      if (found.isEmpty) {
        message = 'Không thấy địa điểm này. Ghi rõ hơn: số nhà, tên đường, phường, tỉnh.';
      }
    } on ApiException catch (e) {
      message = e.message;
    }
    finding = false;
    _notify();
    return message;
  }

  void pick(SitePlaceModel? value) {
    place = value;
    _notify();
  }

  void setRadius(int value) {
    radius = value;
    _notify();
  }

  void clearSearch() {
    hits = null;
    place = null;
    _notify();
  }

  /// Số công trình trong vùng khoanh: (tổng, cần cập nhật).
  ({int total, int stale}) countAround() {
    final p = place;
    final d = data;
    if (p == null || d == null) return (total: 0, stale: 0);
    const distance = Distance();
    final center = LatLng(p.lat, p.lng);
    bool near(double lat, double lng) =>
        distance(center, LatLng(lat, lng)) <= radius;
    var total = 0;
    var stale = 0;
    for (final s in [
      for (final m in d.mine) (m.lat, m.lng, m.recent),
      for (final o in d.others) (o.lat, o.lng, o.recent),
    ]) {
      if (!near(s.$1, s.$2)) continue;
      total++;
      if (!s.$3) stale++;
    }
    return (total: total, stale: stale);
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
