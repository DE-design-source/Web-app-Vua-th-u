import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Lời chào theo giờ Việt Nam của [now].
String homeGreeting(DateTime now) {
  final h = toVietnam(now).hour;
  if (h < 11) return 'Chào buổi sáng!';
  if (h < 14) return 'Chào buổi trưa!';
  if (h < 18) return 'Chào buổi chiều!';
  return 'Chào buổi tối!';
}

const List<String> _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

/// Ngày hôm nay, như "Thứ Bảy, 5 tháng 12".
String homeToday(DateTime now) {
  final v = toVietnam(now);
  return '${_weekdays[v.weekday - 1]}, ${v.day} tháng ${v.month}';
}

/// Trạng thái Trang chủ nhà thầu (`GET /nt/home`).
class ContractorHomeController extends ChangeNotifier {
  ContractorHomeController(this._repository);

  final ContractorRepository _repository;
  bool _disposed = false;
  int _request = 0;

  NtHome? home;
  bool loading = true;
  String error = '';

  /// Công trình đang được nhận (để khoá nút).
  int? claiming;

  /// Câu báo lỗi khi nhận công trình.
  String notice = '';

  List<NtProject> get projects => home?.projects ?? const [];
  List<NtSite> get sites => home?.sites ?? const [];
  bool get isEmpty => projects.isEmpty && sites.isEmpty;

  /// Tên hiện trên thẻ công ty: tên công ty, chưa có thì tên người dùng.
  String get company {
    final h = home;
    if (h == null) return '';
    return h.profile.company.isNotEmpty ? h.profile.company : h.userName;
  }

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = '';
    _notify();
    try {
      final data = await _repository.home();
      if (request != _request) return;
      home = data;
    } on ApiException catch (e) {
      if (request != _request) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }

  /// Nhận công trình Vua Thầu ghi nhận thành dự án của mình; lỗi thì đặt [notice], trả null.
  Future<NtProject?> claim(NtSite site) async {
    if (claiming != null) return null;
    claiming = site.id;
    notice = '';
    _notify();
    NtProject? project;
    try {
      project = await _repository.claimSite(site.id);
    } on ApiException catch (e) {
      notice = e.message;
    }
    claiming = null;
    _notify();
    return project;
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
