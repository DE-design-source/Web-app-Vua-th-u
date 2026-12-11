import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_photo_download.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:material_ui/material_ui.dart';

/// Xem ảnh của dự án / nhật ký: "2 / 9", tên dự án · ngày, GPS · giờ chụp, nút "Tải ảnh về máy".
Future<void> showProjectLogViewer(
  BuildContext context, {
  required ContractorProjectController controller,
  required NtPhotoDownload download,
  required List<NtMedia> media,
  required int start,
  NtLog? log,
}) {
  final name = controller.detail?.project.name ?? '';
  final takenAt = log?.takenAt;
  return showLogViewer(
    context,
    photos: [for (final m in media) controller.photo(m.id, small: false)],
    thumbs: [for (final m in media) controller.photo(m.id)],
    start: start,
    subtitle: [
      name,
      if (takenAt != null) logDay(takenAt),
    ].where((x) => x.isNotEmpty).join(' · '),
    info: switch (log) {
      final l? => LogViewerInfo(
        gps: l.hasGps,
        when: ntReviewClock(l.takenAt),
        place: l.address.isNotEmpty
            ? l.address
            : controller.detail?.project.address ?? '',
      ),
      null => null,
    },
    onDownload: download.isSupported ? (i) => download.save(media[i].id) : null,
  );
}
