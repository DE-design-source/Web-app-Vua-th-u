import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/support/support_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Báo có trả lời mới (luồng 7); true khi bấm "Xem trả lời".
Future<bool> showSupportReplyNotice(
  BuildContext context,
  SupportThread thread,
) async {
  final open = await showAppDialog<bool>(
    context,
    builder: (context) => _ReplyNotice(thread: thread),
  );
  return open ?? false;
}

class _ReplyNotice extends StatelessWidget {
  const _ReplyNotice({required this.thread});

  final SupportThread thread;

  @override
  Widget build(BuildContext context) {
    final about = thread.house?.code ?? thread.title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s3,
      children: [
        AppText('Có trả lời về $about', size: AppTextSize.large, bold: true),
        if (thread.lastText.isNotEmpty)
          AppText(thread.lastText, tone: AppTone.muted, maxLines: 4),
        const SizedBox(height: AppSpace.s1),
        AppButton(
          label: 'Xem trả lời',
          onPressed: () => Navigator.pop(context, true),
        ),
        AppButton(
          label: 'Để sau',
          variant: AppButtonVariant.ghost,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}
