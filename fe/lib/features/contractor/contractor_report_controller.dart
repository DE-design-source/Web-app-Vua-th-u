import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/storage/contractor_settings_store.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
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

/// Báo cáo cho khách hàng: link công khai của một nhật ký, lời nhắn, gửi qua Zalo.
class ContractorReportController extends ChangeNotifier {
  ContractorReportController(
    this._repo,
    this._settings, {
    required this.projectId,
    required this.logId,
    required this._open,
    required this._copy,
    this._clock = DateTime.now,
  });

  final ContractorRepository _repo;
  final ContractorSettingsStore _settings;
  final NtUrlOpener _open;
  final NtClipboard _copy;
  final DateTime Function() _clock;
  final int projectId;
  final int logId;
  bool _disposed = false;

  NtLink? link;
  NtPublicReport? report;
  OwnerContact owner = OwnerContact.empty;
  bool isLoading = false;
  String error = '';
  bool isSending = false;
  bool sent = false;

  /// Lần gửi gần nhất có mở được Zalo không.
  bool openedZalo = false;

  String get url {
    final l = link;
    return l == null ? '' : _repo.webUrl(l.path);
  }

  Future<void> load() async {
    isLoading = true;
    error = '';
    _notify();
    try {
      owner = await _settings.readOwner(projectId);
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

  /// Lời nhắn mặc định theo tên chủ nhà và mô tả nhật ký.
  String greeting(String ownerName) {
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
    final name = ownerName.trim();
    final hi = name.isEmpty ? 'Chào anh chị' : 'Chào $name';
    return '$hi, $dayLabel đội thi công đã '
        '${what.isNotEmpty ? what : 'cập nhật tiến độ công trình ${r.project}'}, '
        'anh chị xem qua ảnh báo cáo công trình ạ, em cám ơn anh chị ạ.';
  }

  /// Chép lời nhắn + link rồi mở Zalo (có SĐT: mở chat với chủ nhà).
  /// SĐT sai: ok = false, câu báo hiện dưới ô SĐT.
  Future<NtOutcome> send({
    required String message,
    required String ownerName,
    required String phone,
  }) async {
    final raw = phone.trim();
    final p = zaloPhone(raw);
    if (raw.isNotEmpty && p == null) {
      return (
        ok: false,
        message: 'SĐT chưa đúng: số di động 10 số, bắt đầu bằng 0. Để trống để mở Zalo.',
      );
    }
    if (isSending) return (ok: false, message: '');
    isSending = true;
    _notify();
    try {
      if (p != null) {
        owner = OwnerContact(name: ownerName.trim(), phone: p);
        await _settings.writeOwner(projectId, owner);
      } else if (owner.phone.isNotEmpty) {
        // Người dùng xoá SĐT đã lưu: quên số cũ, lần sau không tự điền lại.
        owner = OwnerContact(name: ownerName.trim(), phone: '');
        await _settings.writeOwner(projectId, owner);
      }
      await _copy('${message.trim()}\n$url');
      final opened = await _open(zaloUri(p ?? ''));
      openedZalo = opened;
      sent = sent || opened;
      final text = switch ((opened, p)) {
        (true, null) => 'Đã chép lời nhắn và link. Trong Zalo, chọn chủ nhà rồi dán vào ô nhập tin.',
        (true, _) => 'Đã chép lời nhắn và link. Trong Zalo, chạm giữ ô nhập tin, chọn Dán rồi gửi.',
        (false, null) => 'Đã chép lời nhắn và link. Mở Zalo / Messenger, dán vào tin nhắn gửi khách.',
        (false, final String to) =>
          'Không mở được Zalo. Lời nhắn và link đã chép, mở Zalo và gửi cho ${prettyPhone(to)}.',
      };
      return (ok: true, message: text);
    } finally {
      isSending = false;
      _notify();
    }
  }

  /// Chỉ chép link báo cáo.
  Future<String> copyLink() async {
    await _copy(url);
    return 'Đã chép link báo cáo.';
  }

  /// Mở trang báo cáo trên trình duyệt; false khi không mở được.
  Future<bool> openInBrowser() => _open(Uri.parse(url));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
