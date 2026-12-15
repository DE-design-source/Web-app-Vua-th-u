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
  builder: (_) => AccountLinkSheet(
    title: title,
    url: url,
    text: text,
    open: open,
    copy: copy,
  ),
);

/// Câu báo hiện ngay trong bảng: SnackBar của trang nằm bên dưới, bị bảng che mất.
class AccountLinkSheet extends StatefulWidget {
  const AccountLinkSheet({
    super.key,
    required this.title,
    required this.url,
    required this.text,
    required this.open,
    required this.copy,
  });

  final String title;
  final String url;
  final String text;
  final NtUrlOpener open;
  final NtClipboard copy;

  @override
  State<AccountLinkSheet> createState() => _AccountLinkSheetState();
}

class _AccountLinkSheetState extends State<AccountLinkSheet> {
  String _message = '';
  bool _failed = false;

  void _show(String message, {bool failed = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _failed = failed;
    });
  }

  Future<void> _onCopy() async {
    await widget.copy(widget.text);
    _show('Đã chép lời nhắn và link. Dán vào Zalo / Messenger gửi khách.');
  }

  Future<void> _onZalo() async {
    await widget.copy(widget.text);
    final opened = await widget.open(zaloUri());
    _show(
      opened
          ? 'Đã chép lời nhắn và link. Trong Zalo, chọn người nhận rồi dán.'
          : 'Đã chép lời nhắn và link. Mở Zalo / Messenger rồi dán gửi khách.',
    );
  }

  Future<void> _onOpen() async {
    final opened = await widget.open(Uri.parse(widget.url));
    if (!opened) _show('Không mở được trình duyệt.', failed: true);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s3,
    children: [
      AppText(widget.title, size: AppTextSize.large, bold: true),
      AppText(
        widget.url.replaceFirst(RegExp(r'^https?://'), ''),
        size: AppTextSize.small,
        tone: AppTone.muted,
      ),
      if (_message.isNotEmpty)
        AppAlert(
          _message,
          tone: _failed ? AppStatusTone.bad : AppStatusTone.ok,
        ),
      AppButton(
        label: 'Mở Zalo gửi khách',
        icon: AccountIcons.chat,
        onPressed: _onZalo,
      ),
      AppButton(
        label: 'Chép lời nhắn và link',
        icon: AccountIcons.copy,
        variant: AppButtonVariant.secondary,
        onPressed: _onCopy,
      ),
      AppButton(
        label: 'Xem trên trình duyệt',
        icon: AccountIcons.openExternal,
        variant: AppButtonVariant.ghost,
        onPressed: _onOpen,
      ),
    ],
  );
}
