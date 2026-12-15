import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_viewer.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:material_ui/material_ui.dart';

/// Xem ảnh lớn của dự án (ảnh dự án hoặc ảnh một nhật ký [log]), bắt đầu ở ảnh [start].
Future<void> showProjectViewer(
  BuildContext context,
  ContractorProjectController controller,
  List<NtMedia> media,
  int start,
  NtLog? log,
) {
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
        place: l.address,
      ),
      null => null,
    },
  );
}
