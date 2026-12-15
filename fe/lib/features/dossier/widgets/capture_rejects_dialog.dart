import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Báo ảnh, video không được nhận, chờ người dùng đọc xong; không có lý do nào thì không hiện.
Future<void> showCaptureRejects(
  BuildContext context,
  List<String> messages,
) async {
  if (messages.isEmpty) return;
  await showAppDialog<void>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText(
          'Ảnh, video cần xem lại',
          size: AppTextSize.large,
          strong: true,
        ),
        for (final message in messages) AppText(message),
        AppButton(label: 'Đã hiểu', onPressed: () => Navigator.pop(context)),
      ],
    ),
  );
}
