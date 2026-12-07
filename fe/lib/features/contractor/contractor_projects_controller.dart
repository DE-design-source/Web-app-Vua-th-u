import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/project_share.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter/foundation.dart';

/// Màn Dự án (hồ sơ năng lực): danh sách, lọc theo tình trạng, bản đồ.
class ContractorProjectsController extends ChangeNotifier {
  ContractorProjectsController(this._repo);

  final ContractorRepository _repo;
  bool _disposed = false;
  int _request = 0;

  NtHome? home;
  bool loading = true;
  String error = '';

  /// Lỗi của thao tác gần nhất (chia sẻ, nhận công trình).
  String actionError = '';
  bool busy = false;

  /// null = Tất cả.
  NtStatus? filter;
  bool showMap = false;

  List<NtProject> get all => home?.projects ?? const [];

  List<NtProject> get projects => [
    for (final p in all)
      if (filter == null || p.status == filter) p,
  ];

  /// Công trình Vua Thầu ghi nhận: chỉ hiện ở "Tất cả".
  List<NtSite> get sites => filter == null ? home?.sites ?? const [] : const [];

  List<NtProject> get located => [
    for (final p in all)
      if (p.hasLocation) p,
  ];

  int count(NtStatus? status) =>
      status == null ? all.length : all.where((p) => p.status == status).length;

  int get totalProjects => all.length + (home?.sites.length ?? 0);
  int get totalLogs => all.fold(0, (sum, p) => sum + p.logs);
  String get company => home?.profile.company ?? '';
  String get regions => home?.profile.regions ?? '';

  AppPhotoSource? cover(NtProject p) => _repo.coverSource(p.cover, p.coverUrl);
  AppPhotoSource? siteCover(NtSite s) => _repo.coverSource(null, s.coverUrl);

  Future<void> load() async {
    final request = ++_request;
    loading = home == null;
    error = '';
    _notify();
    try {
      final data = await _repo.home();
      if (request != _request) return;
      home = data;
    } on ApiException catch (e) {
      if (request != _request) return;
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

  void toggleMap() {
    showMap = !showMap;
    _notify();
  }

  /// Lời nhắn có link hồ sơ năng lực; null khi lỗi (xem [actionError]).
  Future<String?> portfolioText() => _act(() async {
    final link = await _repo.portfolio();
    return portfolioMessage(company, _repo.webUrl(link.path));
  });

  /// Nhận công trình Vua Thầu ghi nhận thành dự án; trả mã dự án để chụp nhật ký.
  Future<int?> claimSite(int siteId) =>
      _act(() async => (await _repo.claimSite(siteId)).id);

  Future<T?> _act<T>(Future<T> Function() job) async {
    if (busy) return null;
    busy = true;
    actionError = '';
    _notify();
    T? result;
    try {
      result = await job();
    } on ApiException catch (e) {
      actionError = e.message;
    }
    busy = false;
    _notify();
    return result;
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
