import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Chép lời nhắn hồ sơ năng lực vào bộ nhớ tạm rồi mở Zalo để dán gửi khách.
Future<void> sharePortfolioText(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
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
  showAppSnackBar(
    context,
    opened
        ? 'Đã chép link hồ sơ năng lực. Dán vào Zalo / Messenger gửi khách.'
        : 'Đã chép link hồ sơ năng lực. Mở Zalo / Messenger rồi dán gửi khách.',
  );
}

/// Lời nhắn kèm link hồ sơ năng lực `/nt/<mã>`.
String portfolioMessage(String company, String url) {
  final name = displayCompanyName(company);
  return 'Hồ sơ năng lực ${name.isNotEmpty ? name : 'của chúng tôi'}: '
      'các công trình đã và đang thi công, ảnh thực tế có giờ chụp + GPS.\n$url';
}
