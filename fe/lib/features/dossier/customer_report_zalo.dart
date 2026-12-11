import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mở link bằng app ngoài (Zalo, trình duyệt); false khi máy không mở được.
typedef ReportUrlOpener = Future<bool> Function(Uri uri);

/// Chép chữ vào bộ nhớ tạm.
typedef ReportClipboard = Future<void> Function(String text);

Future<bool> openReportUrl(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

Future<void> copyReportText(String text) =>
    Clipboard.setData(ClipboardData(text: text));

final RegExp _vnMobile = RegExp(r'^(?:\+?84|0)([35789]\d{8})$');

/// SĐT di động Việt Nam (0912 345 678, +84912345678, 091.234.5678...) về dạng 0912345678; không phải thì null.
String? zaloPhone(String value) {
  final m = _vnMobile.firstMatch(
    value.trim().replaceAll(RegExp(r'[\s.\-()]'), ''),
  );
  final digits = m?.group(1);
  return digits == null ? null : '0$digits';
}

/// Khung chat Zalo của một SĐT hợp lệ (https://zalo.me/0912345678): máy có Zalo thì vào thẳng app.
Uri zaloChatUri(String phone) =>
    Uri(scheme: 'https', host: 'zalo.me', pathSegments: [phone]);

/// "0912345678" -> "0912 345 678".
String prettyPhone(String phone) => phone.length == 10
    ? '${phone.substring(0, 4)} ${phone.substring(4, 7)} ${phone.substring(7)}'
    : phone;
