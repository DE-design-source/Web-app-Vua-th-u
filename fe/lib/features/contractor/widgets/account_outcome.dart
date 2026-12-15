import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Báo kết quả một thao tác: xong thì báo xanh (câu của máy chủ, không có thì [done]),
/// lỗi thì báo đỏ. Câu rỗng khi lỗi (thao tác đang chạy, bấm trùng) thì không báo.
void showAccountOutcome(
  BuildContext context,
  NtOutcome result, {
  required String done,
}) {
  if (result.ok) {
    return showAppSuccess(
      context,
      result.message.isNotEmpty ? result.message : done,
    );
  }
  if (result.message.isNotEmpty) showAppError(context, result.message);
}
