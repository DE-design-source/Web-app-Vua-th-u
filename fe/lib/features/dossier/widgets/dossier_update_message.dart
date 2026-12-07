import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';

/// Tin cập nhật gửi chủ nhà qua Zalo, soạn từ dữ liệu hồ sơ đã lưu.
String dossierUpdateMessage(DossierDetailModel detail, List<String> stages) {
  final fields = detail.fields;
  final address = fields.address.isNotEmpty
      ? fields.address
      : detail.dossier.address;
  final stage = fields.stage;
  final index = stages.indexOf(stage);
  final next = index >= 0 && index + 1 < stages.length ? stages[index + 1] : '';
  final taken = [for (final photo in detail.photos) ?photo.takenAt];
  final latest = taken.isEmpty
      ? null
      : taken.reduce((a, b) => a.isAfter(b) ? a : b);
  return [
    'Cập nhật công trình ${detail.dossier.code}',
    if (address.isNotEmpty) 'Địa chỉ: $address',
    if (stage.isNotEmpty)
      index >= 0
          ? 'Giai đoạn hiện tại: $stage (mốc ${index + 1}/${stages.length})'
          : 'Giai đoạn hiện tại: $stage',
    if (next.isNotEmpty) 'Tiếp theo: $next',
    'Ảnh đạt: ${detail.validPhotos}/${detail.photos.length}',
    if (latest != null) 'Chụp gần nhất: ${formatDateTime(latest)}',
  ].join('\n');
}
