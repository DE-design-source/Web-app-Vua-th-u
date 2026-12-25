import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:flutter/foundation.dart';

/// Danh sách câu hỏi hỗ trợ của người đang đăng nhập, có tìm theo chữ.
class SupportListController extends ChangeNotifier {
  SupportListController(this._repo);

  final SupportRepository _repo;
  bool _disposed = false;

  List<SupportThread> items = const [];
  bool loading = true;
  bool loaded = false;
  String error = '';
  String query = '';

  Future<void> load() async {
    loading = !loaded;
    error = '';
    _notify();
    try {
      items = await _repo.threads(query: query);
      loaded = true;
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  Future<void> search(String value) {
    query = value.trim();
    return load();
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
