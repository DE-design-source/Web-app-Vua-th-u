import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/features/site/site_repository.dart';
import 'package:flutter/foundation.dart';

/// Chi tiết một công trình công khai.
class PublicSiteController extends ChangeNotifier {
  PublicSiteController(this._repository, this.id);

  final SiteRepository _repository;
  final int id;
  bool _disposed = false;

  bool loading = true;
  String error = '';
  PublicSiteDetailModel? data;

  Future<void> load() async {
    loading = data == null;
    error = '';
    _notify();
    try {
      data = await _repository.publicSite(id);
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
