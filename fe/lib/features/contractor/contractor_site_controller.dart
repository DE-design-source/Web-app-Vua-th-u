import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter/foundation.dart';

/// Chi tiết công khai của công trình Vua Thầu ghi nhận; nhận công trình để chụp nhật ký.
class ContractorSiteController extends ChangeNotifier {
  ContractorSiteController(this._repo, this.site);

  final ContractorRepository _repo;
  final NtSite site;
  bool _disposed = false;

  NtSiteDetail? detail;
  bool loading = true;
  String loadError = '';

  /// Đang nhận công trình; khoá nút chụp.
  bool claiming = false;

  /// Lỗi khi nhận công trình.
  String notice = '';

  /// Ảnh công khai, theo thứ tự của máy chủ.
  List<AppPhotoSource> get photos => [
    for (final url in detail?.photos ?? const <String>[])
      AppPhotoSource(_repo.webUrl(url), const {}),
  ];

  Future<void> load() async {
    loading = detail == null;
    loadError = '';
    _notify();
    try {
      detail = await _repo.siteDetail(site.id);
    } on ApiException catch (e) {
      loadError = e.message;
    }
    loading = false;
    _notify();
  }

  /// Nhận công trình thành dự án của mình; lỗi thì đặt [notice], trả null.
  Future<NtProject?> claim() async {
    if (claiming) return null;
    claiming = true;
    notice = '';
    _notify();
    NtProject? project;
    try {
      project = await _repo.claimSite(site.id);
    } on ApiException catch (e) {
      notice = e.message;
    }
    claiming = false;
    _notify();
    return project;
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
