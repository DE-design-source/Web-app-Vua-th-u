import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:flutter/foundation.dart';

/// Chi tiết một dự án: tiến độ, ảnh dự án, nhật ký thi công.
class ContractorProjectController extends ChangeNotifier {
  ContractorProjectController(this._repo, this.id);

  final ContractorRepository _repo;
  final int id;
  bool _disposed = false;
  int _request = 0;

  NtProjectDetail? detail;
  bool loading = true;
  String loadError = '';

  /// Đang lưu / xoá; khoá các nút thao tác.
  bool busy = false;

  /// Lỗi của thao tác gần nhất.
  String error = '';

  /// Đã đổi dữ liệu: màn danh sách cần tải lại.
  bool changed = false;

  NtLog? get latest {
    final logs = detail?.logs ?? const <NtLog>[];
    return logs.isEmpty ? null : logs.first;
  }

  AppPhotoSource photo(int photoId, {bool small = true}) =>
      AppPhotoSource(_repo.photoUrl(photoId, small: small), _repo.photoHeaders);

  AppPhotoSource? cover(NtProject p) =>
      _repo.coverSource(p.cover, p.coverUrl, small: false);

  Uri videoUri(String src) => _repo.videoUri(src);

  Future<void> load() async {
    final request = ++_request;
    loading = detail == null;
    loadError = '';
    _notify();
    try {
      final data = await _repo.project(id);
      if (request != _request) return;
      detail = data;
    } on ApiException catch (e) {
      if (request != _request) return;
      loadError = e.message;
    }
    loading = false;
    _notify();
  }

  /// "Đánh dấu Hoàn thành" hoặc "Chuyển về Đang thi công".
  Future<String?> toggleStatus() async {
    final project = detail?.project;
    if (project == null) return null;
    final next = project.isDone ? NtStatus.dangThiCong : NtStatus.hoanThanh;
    return _act(() async {
      final saved = await _repo.updateProject(
        id,
        NtProjectInput.withStatus(project, next),
      );
      return saved.message;
    });
  }

  Future<String?> deleteProject() =>
      _act(() => _repo.deleteProject(id), reload: false);

  Future<String?> deleteLog(int logId) =>
      _act(() => _repo.deleteLog(id, logId));

  Future<String?> _act(
    Future<String> Function() job, {
    bool reload = true,
  }) async {
    if (busy) return null;
    busy = true;
    error = '';
    _notify();
    String? message;
    try {
      message = await job();
      changed = true;
    } on ApiException catch (e) {
      error = e.message;
    }
    busy = false;
    _notify();
    if (message != null && reload) await load();
    return message;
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
