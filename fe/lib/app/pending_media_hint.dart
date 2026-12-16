import 'package:buildmap/core/session/api_mapping.dart';
import 'package:buildmap/core/storage/owned_pending_media_store.dart';
import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// CTV mở app: còn ảnh, video chụp thêm cho hồ sơ có sẵn mà chưa tải lên thì nhắc từng hồ sơ
/// (mã HS-xxxxx), có nút "Bỏ" để xoá ảnh treo của hồ sơ đó.
/// Ảnh của hồ sơ mới tự hiện lại ở màn chụp nên không nhắc ở đây.
Future<void> remindPendingMedia(
  BuildContext context,
  OwnedPendingMediaStore store,
) async {
  final Map<String, int> counts;
  try {
    counts = await store.counts();
  } on PendingMediaException {
    // Kho trên máy không đọc được: màn chụp tự báo lỗi này khi mở, ở đây chỉ là lời nhắc.
    return;
  }
  final waiting = [
    for (final MapEntry(:key, :value) in counts.entries)
      if (key.startsWith('dossier-') && int.tryParse(key.substring(8)) != null)
        (scope: key, code: dossierCode(int.parse(key.substring(8))), n: value),
  ];
  for (final w in waiting) {
    if (!context.mounted) return;
    final text =
        'Hồ sơ ${w.code} còn ${w.n} ảnh, video chưa tải lên. '
        'Mở hồ sơ ${w.code} để tải tiếp khi hồ sơ còn sửa được ảnh.';
    // Đang ở màn khác (vd. máy ảnh tự mở): chỉ nhắc, không chặn bằng hộp hỏi.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
      showAppSnackBar(context, text);
      return;
    }
    final drop = await showAppConfirmDialog(
      context,
      title: 'Ảnh chưa tải lên của ${w.code}',
      message: '$text Không cần nữa thì bấm "Bỏ" để xoá khỏi máy.',
      confirmLabel: 'Bỏ',
    );
    if (!drop) continue;
    try {
      await store.removeScope(w.scope);
    } on PendingMediaException catch (e) {
      if (context.mounted) showAppError(context, e.message);
      return;
    }
    if (context.mounted) {
      showAppSuccess(context, 'Đã bỏ ảnh chưa tải lên của ${w.code}.');
    }
  }
}
