import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Mở link bằng app ngoài (trình duyệt, Zalo, gọi điện); false khi máy không mở được.
typedef NtUrlOpener = Future<bool> Function(Uri uri);

/// Chép chữ vào bộ nhớ tạm.
typedef NtClipboard = Future<void> Function(String text);

Future<bool> openExternalUrl(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// Mở trang web của Vua Thầu (hồ sơ năng lực `/nt/...`) ngay trong app: bản web mở ở
/// chính thẻ đang dùng (không bật thẻ mới), điện thoại mở trình duyệt nhúng trong app.
Future<bool> openInAppUrl(Uri uri) async {
  try {
    return await launchUrl(
      uri,
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppBrowserView,
      webOnlyWindowName: '_self',
    );
  } on PlatformException {
    return false;
  }
}

Future<void> copyToClipboard(String text) =>
    Clipboard.setData(ClipboardData(text: text));

final RegExp _vnMobile = RegExp(r'^(?:\+?84|0)([35789]\d{8})$');

/// SĐT di động Việt Nam về dạng 0912345678; không phải SĐT di động thì null.
String? zaloPhone(String value) {
  final m = _vnMobile.firstMatch(
    value.trim().replaceAll(RegExp(r'[\s.\-()]'), ''),
  );
  final digits = m?.group(1);
  return digits == null ? null : '0$digits';
}

/// Chat Zalo với một SĐT; không có SĐT hợp lệ thì mở Zalo.
Uri zaloUri([String phone = '']) {
  final p = zaloPhone(phone);
  return p == null
      ? Uri.parse('https://zalo.me/')
      : Uri(scheme: 'https', host: 'zalo.me', pathSegments: [p]);
}

/// "0912345678" -> "0912 345 678".
String prettyPhone(String phone) => phone.length == 10
    ? '${phone.substring(0, 4)} ${phone.substring(4, 7)} ${phone.substring(7)}'
    : phone;
