import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Chép [text] cập nhật hồ sơ rồi mở Zalo để dán gửi chủ nhà; báo kết quả.
Future<void> shareDossierToZalo(BuildContext context, String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } on PlatformException {
    if (context.mounted) showAppError(context, 'Không chép được nội dung.');
    return;
  }
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse('https://zalo.me/'),
      mode: LaunchMode.externalApplication,
    );
  } on Exception {
    opened = false;
  }
  if (!context.mounted) return;
  showAppSuccess(
    context,
    opened
        ? 'Đã chép nội dung cập nhật. Dán vào Zalo để gửi chủ nhà.'
        : 'Đã chép nội dung cập nhật. Mở Zalo rồi dán để gửi chủ nhà.',
  );
}
