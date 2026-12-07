import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Gửi một link công khai cho khách: chép lời nhắn + link, mở Zalo, xem trên trình duyệt.
Future<void> showAccountLinkSheet(
  BuildContext context, {
  required String title,
  required String url,
  required String text,
  required NtUrlOpener open,
  required NtClipboard copy,
}) => showAppBottomSheet<void>(
  context,
  builder: (sheet) {
    Future<void> onCopy() async {
      await copy(text);
      if (!sheet.mounted) return;
      showAppSnackBar(
        sheet,
        'Đã chép lời nhắn và link. Dán vào Zalo / Messenger gửi khách.',
      );
    }

    Future<void> onZalo() async {
      await copy(text);
      final opened = await open(zaloUri());
      if (!sheet.mounted) return;
      showAppSnackBar(
        sheet,
        opened
            ? 'Đã chép lời nhắn và link. Trong Zalo, chọn người nhận rồi dán.'
            : 'Đã chép lời nhắn và link. Mở Zalo / Messenger rồi dán gửi khách.',
      );
    }

    Future<void> onOpen() async {
      final opened = await open(Uri.parse(url));
      if (!opened && sheet.mounted) {
        showAppSnackBar(sheet, 'Không mở được trình duyệt.');
      }
    }

    return AccountLinkSheet(
      title: title,
      url: url,
      onCopy: onCopy,
      onZalo: onZalo,
      onOpen: onOpen,
    );
  },
);

class AccountLinkSheet extends StatelessWidget {
  const AccountLinkSheet({
    super.key,
    required this.title,
    required this.url,
    required this.onCopy,
    required this.onZalo,
    required this.onOpen,
  });

  final String title;
  final String url;
  final VoidCallback onCopy;
  final VoidCallback onZalo;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s3,
    children: [
      AppText(title, size: AppTextSize.large, bold: true),
      AppText(
        url.replaceFirst(RegExp(r'^https?://'), ''),
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      AppButton(
        label: 'Mở Zalo gửi khách',
        icon: AccountIcons.chat,
        onPressed: onZalo,
      ),
      AppButton(
        label: 'Chép lời nhắn và link',
        icon: AccountIcons.copy,
        variant: AppButtonVariant.secondary,
        onPressed: onCopy,
      ),
      AppButton(
        label: 'Xem trên trình duyệt',
        icon: AccountIcons.openExternal,
        variant: AppButtonVariant.ghost,
        onPressed: onOpen,
      ),
    ],
  );
}
