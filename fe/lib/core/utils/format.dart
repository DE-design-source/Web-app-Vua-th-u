import 'dart:math' as math;

import 'package:intl/intl.dart';

final NumberFormat _number = NumberFormat('#,##0', 'en_US');

/// 35000 → "35.000"
String formatNumber(int value) => _number.format(value).replaceAll(',', '.');

/// 35000 → "35.000đ"
String formatMoney(int value) => '${formatNumber(value)}đ';

/// Giờ Việt Nam (UTC+7), không phụ thuộc múi giờ của máy.
DateTime toVietnam(DateTime value) =>
    value.toUtc().add(const Duration(hours: 7));

String formatDate(DateTime value) =>
    DateFormat('dd/MM/yyyy').format(toVietnam(value));

/// Giờ:phút giờ Việt Nam, vd "14:05".
String formatClock(DateTime value) =>
    DateFormat('HH:mm').format(toVietnam(value));

String formatDateTime(DateTime value) =>
    DateFormat('HH:mm dd/MM/yyyy').format(toVietnam(value));

/// Khoảng cách 2 toạ độ, mét.
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const radius = 6371000.0;
  const rad = math.pi / 180;
  final dLat = (lat2 - lat1) * rad / 2;
  final dLng = (lng2 - lng1) * rad / 2;
  final a =
      math.pow(math.sin(dLat), 2) +
      math.cos(lat1 * rad) * math.cos(lat2 * rad) * math.pow(math.sin(dLng), 2);
  return 2 * radius * math.asin(math.sqrt(a));
}

/// 4.5 → "4,5" (dấu phẩy thập phân).
String formatDecimal(double value, {int digits = 1}) =>
    value.toStringAsFixed(digits).replaceAll('.', ',');

/// "350 m" / "1,2 km"
String formatDistance(double meters) => meters < 1000
    ? '${(meters / 10).round() * 10} m'
    : '${formatDecimal(meters / 1000)} km';

/// "1,5 MB", "12 MB"
String formatMegabytes(int bytes) {
  final mb = bytes / (1024 * 1024);
  return '${formatDecimal(mb, digits: mb < 10 ? 1 : 0)} MB';
}

/// Bao lâu từ ngày chụp [value] tới [now], tính theo ngày giờ Việt Nam:
/// "Hôm nay", "Hôm qua", "5 ngày trước", "2 tháng trước", "1 năm trước".
String formatDaysAgo(DateTime value, DateTime now) {
  DateTime day(DateTime t) {
    final v = toVietnam(t);
    return DateTime.utc(v.year, v.month, v.day);
  }

  final days = day(now).difference(day(value)).inDays;
  if (days <= 0) return 'Hôm nay';
  if (days == 1) return 'Hôm qua';
  if (days < 30) return '$days ngày trước';
  if (days < 365) return '${days ~/ 30} tháng trước';
  return '${days ~/ 365} năm trước';
}
