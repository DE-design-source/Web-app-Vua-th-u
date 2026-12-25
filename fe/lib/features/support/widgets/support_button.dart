import 'package:buildmap/features/support/support_unread_controller.dart';
import 'package:buildmap/shared/ui/app_chat.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút "Hỗ trợ" ở đầu trang, chấm đỏ khi có trả lời chưa xem.
class SupportButton extends StatelessWidget {
  const SupportButton({
    super.key,
    required this.unread,
    required this.onPressed,
    this.color,
  });

  final SupportUnreadController unread;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: unread,
    builder: (context, _) => AppDotIconButton(
      icon: AppIcons.chat,
      label: 'Hỗ trợ',
      dot: unread.hasUnread,
      color: color,
      onPressed: onPressed,
    ),
  );
}
