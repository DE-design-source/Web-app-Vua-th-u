/// Đổi mã của máy chủ Vua Thầu sang mã dùng trong app và ngược lại.
library;

const Map<String, String> _statuses = {
  'nhap': 'draft',
  'tra_lai': 'returned',
  'cho_duyet': 'pending',
  'tu_choi': 'rejected',
  'da_duyet': 'approved',
  'da_chi': 'paid',
};

const Map<String, String> _tabs = {
  'can_lam': 'todo',
  'dang_duyet': 'reviewing',
  'da_duyet': 'approved',
  'da_nhan': 'paid',
  'tu_choi': 'rejected',
};

const Map<String, String> _fields = {
  'anh': 'photos',
  'contractor_name': 'contractorName',
  'contractor_phone': 'contractorPhone',
};

/// "nhap" → "draft"; mã lạ giữ nguyên.
String statusFromApi(String value) => _statuses[value] ?? value;

/// "can_lam" → "todo"; "" (tất cả) giữ nguyên.
String tabFromApi(String value) => _tabs[value] ?? value;

String tabToApi(String value) =>
    _tabs.entries.where((e) => e.value == value).firstOrNull?.key ?? value;

/// Khoá ô của máy chủ ("contractor_name") → khoá ô trong app ("contractorName").
String fieldFromApi(String value) => _fields[value] ?? value;

/// Mã hồ sơ như app Vua Thầu: 12 → "HS-00012".
String dossierCode(int id) => 'HS-${id.toString().padLeft(5, '0')}';

const Duration _vietnam = Duration(hours: 7);

/// "2026-11-20 11:21" (giờ Việt Nam) → thời điểm UTC; sai dạng trả null.
DateTime? parseVietnamMinute(String value) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})$')
      .firstMatch(value.trim());
  if (m == null) return null;
  final parts = [for (var i = 1; i <= 5; i++) int.parse(m.group(i) ?? '0')];
  return DateTime.utc(
    parts[0],
    parts[1],
    parts[2],
    parts[3],
    parts[4],
  ).subtract(_vietnam);
}

/// Thời điểm → "2026-11-20 11:21" theo giờ Việt Nam (trường `t` trong meta ảnh).
String formatVietnamMinute(DateTime value) {
  final v = value.toUtc().add(_vietnam);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${v.year}-${two(v.month)}-${two(v.day)} '
      '${two(v.hour)}:${two(v.minute)}';
}

/// "20/11/2026" → nửa đêm ngày đó theo giờ Việt Nam (UTC); sai dạng trả null.
DateTime? parseVietnamDate(String value) {
  final m = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(value.trim());
  if (m == null) return null;
  return DateTime.utc(
    int.parse(m.group(3) ?? '0'),
    int.parse(m.group(2) ?? '0'),
    int.parse(m.group(1) ?? '0'),
  ).subtract(_vietnam);
}
