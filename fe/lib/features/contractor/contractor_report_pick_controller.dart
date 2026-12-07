import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// "Gửi báo cáo cho khách": chọn dự án để gửi báo cáo nhật ký mới nhất.
class ContractorReportPickController extends ChangeNotifier {
  ContractorReportPickController(this._repository);

  final ContractorRepository _repository;
  bool _disposed = false;

  List<NtProject>? rows;
  bool loading = true;
  String error = '';

  /// Null là tất cả.
  NtStatus? filter;

  /// Dự án đang mở nhật ký mới nhất.
  int? opening;

  /// Câu báo khi không mở được báo cáo.
  String notice = '';

  List<NtProject> get items => [
    for (final p in rows ?? const <NtProject>[])
      if (filter == null || p.status == filter) p,
  ];

  Future<void> load() async {
    loading = true;
    error = '';
    _notify();
    try {
      rows = await _repository.projects();
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    _notify();
  }

  void select(NtStatus? status) {
    if (status == filter) return;
    filter = status;
    _notify();
  }

  /// Nhật ký mới nhất của [project]; null (kèm [notice]) khi chưa có hoặc lỗi.
  Future<int?> latestLog(NtProject project) async {
    notice = '';
    if (project.logs == 0) {
      notice =
          'Dự án này chưa có nhật ký. Chụp nhật ký hôm nay '
          'rồi gửi báo cáo cho khách.';
      _notify();
      return null;
    }
    if (opening != null) return null;
    opening = project.id;
    _notify();
    int? logId;
    try {
      final detail = await _repository.project(project.id);
      logId = detail.logs.firstOrNull?.id;
    } on ApiException catch (e) {
      notice = e.message;
    }
    opening = null;
    _notify();
    return logId;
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
