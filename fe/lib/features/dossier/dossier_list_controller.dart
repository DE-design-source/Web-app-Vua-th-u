import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/dossier/dossier_model.dart';
import 'package:buildmap/features/dossier/dossier_repository.dart';
import 'package:flutter/foundation.dart';

class DossierListController extends ChangeNotifier {
  DossierListController(this._repository);

  final DossierRepository _repository;
  bool _disposed = false;
  int _request = 0;

  String tab = '';
  bool loading = true;
  String error = '';
  DossierSummaryModel? summary;
  List<DossierModel> items = const [];

  /// Máy chủ còn hồ sơ sau những hồ sơ đang hiện: hiện nút "Tải thêm".
  bool hasMore = false;
  bool loadingMore = false;

  Future<void> selectTab(String key) async {
    if (key == tab) return;
    tab = key;
    items = const [];
    hasMore = false;
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    loadingMore = false;
    error = '';
    _notify();
    try {
      final home = await _repository.home(tab);
      if (request != _request) return;
      summary = home.summary;
      items = home.items;
      hasMore = home.hasMore;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Tải trang kế tiếp, nối vào cuối; bỏ hồ sơ đã có (danh sách đổi giữa hai lần tải).
  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final request = _request;
    loadingMore = true;
    error = '';
    _notify();
    try {
      final home = await _repository.home(tab, offset: items.length);
      if (request != _request) return;
      final known = {for (final d in items) d.id};
      summary = home.summary;
      items = [...items, ...home.items.where((d) => !known.contains(d.id))];
      hasMore = home.hasMore && home.items.isNotEmpty;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loadingMore = false;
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
