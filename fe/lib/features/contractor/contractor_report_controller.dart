import 'dart:ui';

import 'package:buildmap/core/device/text_share.dart';
import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:flutter/foundation.dart';

/// Hạng mục chọn nhanh ở đầu mô tả nhật ký ("Cốp pha, Cốt thép. Lắp cốp pha...").
const List<String> ntReportCategories = [
  'Cốp pha',
  'Cốt thép',
  'Đổ bê tông',
  'Xây tô',
];

/// Báo cáo cho khách hàng: link công khai của một nhật ký, lời nhắn, chia sẻ qua bảng chia sẻ của máy (30/12/2026).
class ContractorReportController extends ChangeNotifier {
  ContractorReportController(
    this._repo, {
    required this.projectId,
    required this.logId,
    required this._share,
    required this._copy,
    this._clock = DateTime.now,
  });

  final ContractorRepository _repo;
  final TextSharer _share;
  final NtClipboard _copy;
  final DateTime Function() _clock;
  final int projectId;
  final int logId;
  bool _disposed = false;

  NtLink? link;
  NtPublicReport? report;
  bool isLoading = false;
  String error = '';
  bool isSharing = false;

  String get url {
    final l = link;
    return l == null ? '' : _repo.webUrl(l.path);
  }

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    try {
      final l = await _repo.logReport(projectId, logId);
      link = l;
      report = await _repo.publicReport(l.code);
    } on ApiException catch (e) {
      error = e.message;
    }
    isLoading = false;
    _notify();
  }

  /// Nhật ký chụp hôm nay (giờ Việt Nam); nhật ký cũ thì lời nhắn ghi ngày chụp.
  bool get isToday => switch (report) {
    final r? => formatDate(r.takenAt) == formatDate(_clock()),
    null => true,
  };

  String get dayLabel => switch (report) {
    final r? when !isToday => 'ngày ${formatDate(r.takenAt)}',
    _ => 'hôm nay',
  };

  /// Hạng mục có trong mô tả nhật ký.
  List<String> get categories {
    final note = report?.note ?? '';
    return [
      for (final c in ntReportCategories)
        if (note.startsWith(c) || note.contains('$c,') || note.contains('$c.'))
          c,
    ];
  }

  /// Lời nhắn mặc định theo mô tả nhật ký.
  String greeting() {
    final r = report;
    if (r == null) return '';
    var note = r.note.trim();
    var cats = '';
    final dot = note.indexOf('. ');
    final head = dot > 0
        ? note.substring(0, dot)
        : note.replaceAll(RegExp(r'\.$'), '');
    if (head.isNotEmpty &&
        head.split(', ').every(ntReportCategories.contains)) {
      cats = head.toLowerCase();
      note = dot > 0 ? note.substring(dot + 2).trim() : '';
    }
    if (note.endsWith('.')) note = note.substring(0, note.length - 1);
    final low = note.isEmpty ? '' : note[0].toLowerCase() + note.substring(1);
    final what = [
      if (cats.isNotEmpty) cats,
      if (low.isNotEmpty) low,
    ].join(', ');
    return 'Chào anh chị, $dayLabel đội thi công đã '
        '${what.isNotEmpty ? what : 'cập nhật tiến độ công trình ${r.project}'}, '
        'anh chị xem qua ảnh báo cáo công trình ạ, em cám ơn anh chị ạ.';
  }

  /// Mở bảng chia sẻ với lời nhắn + link báo cáo; không mở được thì chép vào bộ nhớ tạm.
  /// Trả câu báo khi không mở được; rỗng khi đã mở.
  Future<String> share(String message, {Rect? origin}) async {
    if (isSharing || report == null) return '';
    isSharing = true;
    _notify();
    try {
      final text = [message.trim(), url].where((t) => t.isNotEmpty).join('\n');
      if (await _share(text, origin: origin)) return '';
      await _copy(text);
      return 'Chưa mở được bảng chia sẻ. Đã chép lời nhắn và link, dán vào Zalo / Messenger để gửi khách.';
    } finally {
      isSharing = false;
      _notify();
    }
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
