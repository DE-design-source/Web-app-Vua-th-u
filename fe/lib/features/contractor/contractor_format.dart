import 'dart:math' as math;

import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';

/// Ngày lịch (giờ Việt Nam) của một thời điểm.
DateTime _day(DateTime value) {
  final v = toVietnam(value);
  return DateTime.utc(v.year, v.month, v.day);
}

/// Ngày thi công thứ mấy (đã xong: tổng số ngày); tối thiểu 1.
int daysOf(NtProject project, DateTime now) {
  final started = project.startedOn;
  if (started == null) return 1;
  final end = _day(project.finishedOn ?? now);
  return math.max(1, end.difference(_day(started)).inDays + 1);
}

/// Dự án đã cập nhật nhật ký hôm nay chưa.
sealed class NtFreshness {
  const NtFreshness();

  String get label;
}

/// Đã hoàn thành (chữ phụ).
final class NtFreshDone extends NtFreshness {
  const NtFreshDone();

  @override
  String get label => 'Đã hoàn thành';
}

/// Chưa có nhật ký nào (cảnh báo).
final class NtFreshNoLog extends NtFreshness {
  const NtFreshNoLog();

  @override
  String get label => 'Chưa có nhật ký';
}

/// Đã cập nhật hôm nay (thành công).
final class NtFreshToday extends NtFreshness {
  const NtFreshToday();

  @override
  String get label => 'Cập nhật hôm nay';
}

/// Lần cuối cách đây [days] ngày: hôm qua (thành công), lâu hơn (cảnh báo).
final class NtFreshStale extends NtFreshness {
  const NtFreshStale(this.days);

  final int days;

  bool get isYesterday => days == 1;

  @override
  String get label => isYesterday
      ? 'Cập nhật hôm qua'
      : 'Chưa cập nhật hôm nay · lần cuối $days ngày trước';
}

NtFreshness freshness(NtProject project, DateTime now) {
  if (project.isDone) return const NtFreshDone();
  final last = project.lastLog;
  if (last == null) return const NtFreshNoLog();
  final days = _day(now).difference(_day(last)).inDays;
  if (days <= 0) return const NtFreshToday();
  return NtFreshStale(days);
}

String statusLabel(NtStatus status) => switch (status) {
  NtStatus.hoanThanh => 'Hoàn thành',
  NtStatus.dangThiCong => 'Đang thi công',
};

/// Bộ lọc dự án: null là tất cả.
const List<(NtStatus?, String)> ntStatusFilters = [
  (null, 'Tất cả'),
  (NtStatus.dangThiCong, 'Đang thi công'),
  (NtStatus.hoanThanh, 'Hoàn thành'),
];

/// Bộ lọc màn Khám phá: (giá trị gửi máy chủ, nhãn).
const List<(String, String)> ntExploreFilters = [
  ('all', 'Tất cả'),
  ('to_doi', 'Tổ đội'),
  ('thau_phu', 'Thầu phụ'),
  ('tong_thau', 'Tổng thầu'),
  ('verified', 'Đã xác minh'),
  // Máy chủ lọc "near" trong bán kính 10 km (exploreNearKm).
  ('near', '< 10 km'),
];

/// Loại công trình ở form Đăng dự án.
const List<String> ntProjectKinds = [
  'Nhà phố',
  'Biệt thự',
  'Căn hộ',
  'Sửa chữa',
  'Văn phòng',
  'Khác',
];

/// Chuyên môn ở hồ sơ công ty.
const List<String> ntSpecialties = [
  'Nhà phố',
  'Biệt thự',
  'Căn hộ',
  'Sửa chữa',
  'Nội thất',
  'Văn phòng',
];

/// Hai chữ đầu: chữ đầu của từ đầu và từ cuối, viết hoa.
String initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  final first = words.first[0];
  return (words.length > 1 ? first + words.last[0] : first).toUpperCase();
}

const List<String> _companyWords = [
  'công ty',
  'cty',
  'tnhh',
  'cổ phần',
  'cp',
  'xây dựng',
  'thương mại',
  'dịch vụ',
  'kiến trúc',
  'nội thất',
  'thiết kế',
  'một thành viên',
  'mtv',
  'và',
  '&',
];

/// Chữ viết tắt tên công ty, bỏ "Công ty, TNHH, Xây dựng..."
/// (vd "Công ty TNHH Xây dựng Hùng Phát" -> "HP").
String coInitials(String name) {
  var n = ' ${name.toLowerCase()} ';
  for (final w in _companyWords) {
    n = n.replaceAll(' $w ', ' ');
  }
  n = n.trim();
  return initials(n.isNotEmpty ? n : name).toUpperCase();
}

/// Điểm đánh giá: 5 -> "5", 4.8 -> "4.8".
String ratingText(double rating) => rating == rating.truncateToDouble()
    ? rating.toInt().toString()
    : rating.toString();

/// "5 phút trước", "3 giờ trước", "Hôm qua", "4 ngày trước" (màn Khám phá).
String timeAgo(DateTime value, DateTime now) {
  final m = now.difference(value).inMinutes;
  if (m < 60) return '${m < 1 ? 1 : m} phút trước';
  if (m < 60 * 24) return '${m ~/ 60} giờ trước';
  final d = m ~/ (60 * 24);
  return d == 1 ? 'Hôm qua' : '$d ngày trước';
}

const String _accented =
    'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
const String _plain =
    'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

/// Bỏ dấu, chữ thường: tìm "an khanh" ra "Phường An Khánh".
String fold(String value) {
  final out = StringBuffer();
  for (final ch in value.toLowerCase().split('')) {
    final i = _accented.indexOf(ch);
    out.write(i >= 0 ? _plain[i] : ch);
  }
  return out.toString();
}
