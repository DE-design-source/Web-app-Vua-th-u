import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Mở bảng chia sẻ của máy với một đoạn chữ; false khi không mở được.
/// [origin]: vùng của nút bấm trên màn hình, iPad cần để neo bảng chia sẻ.
typedef TextSharer = Future<bool> Function(String text, {Rect? origin});

/// Bảng chia sẻ của Android, iPhone (Zalo, Messenger...) hoặc của trình duyệt trên web.
/// Android trả `unavailable` cả khi đã mở bảng: chỉ coi là không mở được trên web.
Future<bool> shareText(String text, {Rect? origin}) async {
  try {
    final result = await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin),
    );
    return !(kIsWeb && result.status == ShareResultStatus.unavailable);
  } on PlatformException {
    return false;
  }
}
