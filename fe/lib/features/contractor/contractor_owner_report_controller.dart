import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_report_controller.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// "Báo cáo khách hàng" dựng trong app (mở từ "Xem hồ sơ" ở Khám phá).
/// Tin chỉ có link hồ sơ năng lực `/nt/<mã>`: lấy link báo cáo `/bc/<mã>` của dự án trùng tên
/// (không có thì dự án mới nhất có nhật ký) rồi tải `GET /public/bc/{mã}`.
class ContractorOwnerReportController extends ChangeNotifier {
  ContractorOwnerReportController(
    this._repo, {
    required this.portfolio,
    required this.project,
  });

  final ContractorRepository _repo;

  /// Hồ sơ năng lực `/nt/<mã>`.
  final String portfolio;

  /// Tên dự án trên tin Khám phá.
  final String project;
  bool _disposed = false;

  NtPublicReport? report;
  bool isLoading = false;
  String error = '';

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    try {
      final code = await _code();
      if (code == null) {
        error = 'Nhà thầu chưa có nhật ký thi công để xem.';
      } else {
        report = await _repo.publicReport(code);
      }
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    _notify();
  }

  Future<String?> _code() async {
    final all = await _repo.publicPortfolio(portfolio);
    final withReport = [
      for (final p in all)
        if (p.report.isNotEmpty) p,
    ];
    final match =
        withReport.where((p) => p.name == project).firstOrNull ??
        withReport.firstOrNull;
    return match?.report.split('/').last;
  }

  /// Hạng mục của nhật ký mới nhất (theo mô tả), không có thì loại công trình.
  String get stage {
    final r = report;
    if (r == null) return '';
    final note = r.note.trim();
    for (final c in ntReportCategories) {
      if (note.startsWith(c) || note.contains('$c,') || note.contains('$c.')) {
        return c;
      }
    }
    return r.kind;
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
