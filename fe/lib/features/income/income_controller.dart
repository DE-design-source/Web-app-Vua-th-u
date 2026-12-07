import 'package:buildmap/core/network/api_exception.dart';
import 'package:flutter/foundation.dart';

/// Tải một dữ liệu chỉ đọc: thu nhập hoặc chi tiết phiếu chi.
class IncomeController<T> extends ChangeNotifier {
  IncomeController(this._fetch);

  final Future<T> Function() _fetch;
  bool _disposed = false;

  bool loading = true;
  String error = '';
  T? data;

  Future<void> load() async {
    loading = data == null;
    error = '';
    _notify();
    try {
      data = await _fetch();
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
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
