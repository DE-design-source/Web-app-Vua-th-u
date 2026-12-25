import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/support/support_unread_controller.dart';
import 'package:buildmap/features/support/widgets/support_reply_notice.dart';
import 'package:material_ui/material_ui.dart';

/// Mở trang hỗ trợ từ khung tab; về thì hỏi lại số tin chưa xem.
Future<void> openSupport(
  BuildContext context,
  SupportUnreadController unread, [
  String route = AppRoutes.support,
]) async {
  await Navigator.pushNamed<Object?>(context, route);
  await unread.refresh();
}

/// Có trả lời mới chưa báo và người dùng đang ở khung tab (không ở màn chụp, trang con):
/// hiện câu báo "Có trả lời về ..." một lần cho mỗi tin mới.
Future<void> noticeSupportReply(
  BuildContext context,
  SupportUnreadController unread,
) async {
  if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
  final thread = unread.takeNotice();
  if (thread == null) return;
  final open = await showSupportReplyNotice(context, thread);
  if (!open || !context.mounted) return;
  await openSupport(context, unread, AppRoutes.supportThread(thread.id));
}
