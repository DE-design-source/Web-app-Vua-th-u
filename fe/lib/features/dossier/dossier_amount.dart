import 'package:buildmap/features/dossier/dossier_detail_model.dart';

/// Tiền hiện cho CTV, như web: nháp / trả lại tính theo ảnh đạt; đã gửi lấy
/// tiền hồ sơ (có thể đã sửa tay); bị từ chối không trả tiền.
extension DossierShownAmount on DossierDetailModel {
  int get shownAmount => switch (dossier.status) {
    'draft' || 'returned' => estimatedAmount,
    'rejected' => 0,
    _ => dossier.amount,
  };
}
