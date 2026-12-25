import 'dart:async';

import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/features/support/support_repository.dart';
import 'package:material_ui/material_ui.dart';

/// Chấm đỏ ở nút Hỗ trợ và câu báo "Có trả lời": hỏi máy chủ định kỳ và khi mở lại app.
class SupportUnreadController extends ChangeNotifier {
  SupportUnreadController(
    this._repo, {
    this.every = const Duration(seconds: 45),
  });

  final SupportRepository _repo;
  final Duration every;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;
  bool _disposed = false;
  bool _busy = false;

  /// Tin đã báo (câu hỏi + giờ tin cuối): mỗi tin mới chỉ báo một lần.
  final Set<String> _noticed = {};

  int count = 0;
  SupportThread? latest;

  /// Lỗi lần hỏi gần nhất; giữ số cũ, lần sau hỏi lại.
  String error = '';

  bool get hasUnread => count > 0;

  void start() {
    _timer ??= Timer.periodic(every, (_) => unawaited(refresh()));
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_busy || _disposed) return;
    _busy = true;
    try {
      final result = await _repo.unread();
      count = result.count;
      latest = result.latest;
      error = '';
    } on ApiException catch (e) {
      error = e.message;
    }
    _busy = false;
    if (!_disposed) notifyListeners();
  }

  /// Câu hỏi có trả lời mới chưa báo; đánh dấu đã báo. Null khi không có gì mới.
  SupportThread? takeNotice() {
    final t = latest;
    if (t == null || t.unread <= 0) return null;
    final key = '${t.id}:${t.lastAt?.toIso8601String()}';
    if (!_noticed.add(key)) return null;
    return t;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }
}
