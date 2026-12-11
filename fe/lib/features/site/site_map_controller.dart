import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:flutter/foundation.dart';

/// Nhóm ghim đang hiện trên bản đồ.
enum SiteFilter { all, mine, recent, stale }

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

  /// Hai chip theo ngày đếm cả công trình của tôi (cùng mốc [SiteMapModel.dupDays]) nên
  /// "Tất cả" = "Chưa quá N ngày" + "Quá N ngày". Mọi công trình đều mới chụp thì "Tất cả"
  /// bằng "Chưa quá N ngày" và "Quá N ngày" là 0: đúng dữ liệu, không phải lọc hỏng.
  int count(SiteFilter f) {
    final d = data;
    if (d == null) return 0;
    int byAge({required bool recent}) =>
        d.mine.where((s) => s.recent == recent).length +
        d.others.where((s) => s.recent == recent).length;
    return switch (f) {
      SiteFilter.all => d.mine.length + d.others.length,
      SiteFilter.mine => d.mine.length,
      SiteFilter.recent => byAge(recent: true),
      SiteFilter.stale => byAge(recent: false),
    };
  }

  void select(SiteFilter value) {
    filter = value;
    _notify();
  }

  /// Công trình của tôi có địa chỉ chứa [query], không phân biệt dấu và hoa thường.
  List<MySiteModel> search(String query) {
    final key = foldVietnamese(query).trim();
    final d = data;
    if (key.isEmpty || d == null) return const [];
    final found = [
      for (final site in d.mine)
        if (foldVietnamese(site.address).contains(key)) site,
    ];
    if (found.isNotEmpty && !showMine) select(SiteFilter.all);
    return found;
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

const String _marked =
    'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
final String _plain =
    '${'a' * 17}${'e' * 11}${'i' * 5}${'o' * 17}${'u' * 11}${'y' * 5}d';

/// Chữ thường, bỏ dấu tiếng Việt (cả dạng dựng sẵn lẫn dạng tổ hợp).
String foldVietnamese(String text) {
  final out = StringBuffer();
  for (final ch in text.toLowerCase().split('')) {
    final unit = ch.codeUnitAt(0);
    if (unit >= 0x300 && unit <= 0x36F) continue;
    final i = _marked.indexOf(ch);
    out.write(i < 0 ? ch : _plain[i]);
  }
  return out.toString();
}
