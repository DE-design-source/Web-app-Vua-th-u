import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:flutter/foundation.dart';

/// Danh sách công trình để thẩm định: tìm, tải lại, tải thêm từng trang.
class AppraisalListController extends ChangeNotifier {
  AppraisalListController(this._repository);

  final AppraisalRepository _repository;
  bool _disposed = false;
  int _request = 0;
  int _page = 1;
  int _pages = 1;

  String query = '';
  AppraisalScoreFilter filter = AppraisalScoreFilter.all;
  bool loading = true;
  bool loadingMore = false;
  String error = '';
  int found = 0;
  List<AppraisalProjectModel> items = const [];

  /// Máy chủ còn trang sau: hiện nút "Tải thêm".
  bool get hasMore => _page < _pages;

  /// Đang tìm theo chữ: danh sách rỗng là "không tìm thấy", không phải "chưa có".
  bool get isSearching => query.isNotEmpty;

  Future<void> search(String text) async {
    final q = text.trim();
    if (q == query && !loading && error.isEmpty) return;
    query = q;
    items = const [];
    found = 0;
    _pages = 1;
    await load();
  }

  Future<void> setFilter(AppraisalScoreFilter value) async {
    if (value == filter) return;
    filter = value;
    items = const [];
    found = 0;
    _pages = 1;
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    loadingMore = false;
    error = '';
    _notify();
    try {
      final page = await _repository.projects(query: query, filter: filter);
      if (request != _request) return;
      items = page.items;
      found = page.found;
      _page = page.page;
      _pages = page.pages;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Tải trang kế tiếp, nối vào cuối; bỏ công trình đã có (danh sách đổi giữa hai lần tải).
  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final request = _request;
    loadingMore = true;
    error = '';
    _notify();
    try {
      final page = await _repository.projects(
        query: query,
        page: _page + 1,
        filter: filter,
      );
      if (request != _request) return;
      final known = {for (final p in items) p.id};
      items = [...items, ...page.items.where((p) => !known.contains(p.id))];
      found = page.found;
      _page = page.page;
      _pages = page.items.isEmpty ? page.page : page.pages;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loadingMore = false;
    _notify();
  }

  /// Vừa lưu phiếu ở trang chi tiết: gắn nhãn "Đã chấm" mà không tải lại cả danh sách.
  /// Đang lọc "Chưa chấm": bỏ công trình đó khỏi danh sách.
  void markAppraised(int id) {
    final index = items.indexWhere((p) => p.id == id);
    if (index < 0 || items[index].isAppraised) return;
    if (filter == AppraisalScoreFilter.todo) {
      items = [...items]..removeAt(index);
      found = found > 0 ? found - 1 : 0;
      _notify();
      return;
    }
    items = [...items]..[index] = items[index].appraised();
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
