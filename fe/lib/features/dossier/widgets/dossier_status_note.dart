import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/features/dossier/widgets/dossier_icons.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_note.dart';
import 'package:material_ui/material_ui.dart';

/// Hộp báo trạng thái dưới đầu trang, như app cũ: trả lại, từ chối, chờ duyệt.
class DossierStatusNote extends StatelessWidget {
  const DossierStatusNote(this.detail, {super.key});

  /// Hồ sơ ở trạng thái này có hộp báo không.
  static bool shown(DossierDetailModel detail) {
    final dossier = detail.dossier;
    return switch (dossier.status) {
      'returned' => dossier.note.isNotEmpty,
      'rejected' || 'pending' => true,
      _ => false,
    };
  }

  final DossierDetailModel detail;

  @override
  Widget build(BuildContext context) {
    final note = detail.dossier.note;
    return switch (detail.dossier.status) {
      'returned' => AppNote(
        title: 'Admin trả lại, bạn cần sửa',
        message: note,
        icon: DossierIcons.returned,
        tone: AppStatusTone.warn,
      ),
      'rejected' => AppNote(
        title: 'Hồ sơ bị từ chối',
        message: note.isNotEmpty ? note : 'Không có lý do.',
        icon: DossierIcons.rejected,
        tone: AppStatusTone.bad,
      ),
      _ => const AppNote(
        title: 'Đã gửi, đang chờ admin duyệt',
        message: 'Bạn sẽ thấy kết quả ngay trên trang này.',
        icon: AppIcons.clock,
      ),
    };
  }
}
