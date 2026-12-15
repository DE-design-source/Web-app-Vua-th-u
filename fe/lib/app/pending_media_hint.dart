import 'package:buildmap/core/storage/pending_media_store.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// CTV mở app: còn ảnh, video chụp thêm cho hồ sơ có sẵn mà chưa tải lên thì nhắc mở lại hồ sơ đó.
/// Ảnh của hồ sơ mới tự hiện lại ở màn chụp nên không nhắc ở đây.
Future<void> remindPendingMedia(
  BuildContext context,
  PendingMediaStore store,
) async {
  final Map<String, int> counts;
  try {
    counts = await store.counts();
  } on PendingMediaException {
    // Kho trên máy không đọc được: màn chụp tự báo lỗi này khi mở, ở đây chỉ là lời nhắc.
    return;
  }
  final waiting = counts.entries.where(
    (e) => e.key.startsWith('dossier-') && e.key != 'dossier-new',
  );
  final total = waiting.fold<int>(0, (sum, e) => sum + e.value);
  if (total == 0 || !context.mounted) return;
  showAppSnackBar(
    context,
    'Còn $total ảnh, video chưa tải lên ở ${waiting.length} hồ sơ. '
    'Mở hồ sơ, bấm "Chụp thêm bằng camera" để tải tiếp.',
  );
}
