import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/public_site_list_model.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:flutter/foundation.dart';

/// Trang chủ của khách: công trình CTV đã chụp, mới chụp trước.
class PublicSiteListController extends ChangeNotifier {
  PublicSiteListController(this._repository);

  final SiteRepository _repository;
  bool _disposed = false;

  bool loading = true;
  String error = '';
  PublicSiteListModel? data;

  Future<void> load() async {
    loading = data == null;
    error = '';
    _notify();
    try {
      data = await _repository.publicList();
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  String photoUrl(String path) => _repository.webUrl(path);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
