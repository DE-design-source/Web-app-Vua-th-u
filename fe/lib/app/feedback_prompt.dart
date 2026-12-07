import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/features/feedback/feedback_repository.dart';
import 'package:buildmap/features/feedback/widgets/feedback_sheet.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Mở bảng đánh giá app; true khi người dùng đã gửi.
Future<bool> openFeedbackSheet(
  BuildContext context,
  FeedbackRepository repository,
) async {
  final sent = await showAppBottomSheet<bool>(
    context,
    builder: (_) => FeedbackSheet(repository: repository),
  );
  if (sent == true && context.mounted) {
    showAppSnackBar(context, 'Cảm ơn bạn đã đánh giá!');
  }
  return sent ?? false;
}

/// Hỏi đánh giá khi máy chủ báo đã tới lúc; bỏ qua thì hẹn lần sau.
Future<void> askFeedbackIfDue(
  BuildContext context,
  FeedbackRepository repository,
) async {
  try {
    if (!await repository.shouldAsk() || !context.mounted) return;
    if (!await openFeedbackSheet(context, repository)) await repository.later();
  } on ApiException {
    return;
  }
}
