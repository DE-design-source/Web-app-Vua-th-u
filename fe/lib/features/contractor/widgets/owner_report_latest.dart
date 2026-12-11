import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_report_model.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/features/contractor/widgets/owner_report_grid.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "CẬP NHẬT MỚI NHẤT": dự án, ngày giờ, hạng mục; lưới ảnh; ghi chú; thẻ Tiến độ công trình.
class OwnerReportLatest extends StatelessWidget {
  const OwnerReportLatest({
    super.key,
    required this.report,
    required this.stage,
    required this.photos,
    required this.onOpen,
  });

  final NtPublicReport report;
  final String stage;

  /// Link ảnh nhỏ.
  final List<String> photos;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final note = r.note.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s4,
        AppSpace.s4,
        AppSpace.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s1,
            children: [
              const AppText(
                'CẬP NHẬT MỚI NHẤT',
                size: AppTextSize.caption,
                tone: AppTone.link,
                bold: true,
              ),
              AppText(r.project, size: AppTextSize.title, bold: true),
              Wrap(
                spacing: AppSpace.s2,
                runSpacing: AppSpace.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppText(
                    ntReviewClock(r.takenAt),
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                  if (stage.isNotEmpty)
                    AppPill(stage, tone: AppStatusTone.done),
                ],
              ),
            ],
          ),
          if (photos.isNotEmpty)
            OwnerReportGrid(photos: photos, onOpen: onOpen),
          if (note.isNotEmpty) AppText('“$note”'),
          _Progress(report: r),
        ],
      ),
    );
  }
}

/// Hộp xám "Tiến độ công trình": %, thanh tiến độ, "Ngày N · N nhật ký · N ảnh".
class _Progress extends StatelessWidget {
  const _Progress({required this.report});

  final NtPublicReport report;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final r = report;
    final progress = r.progress.clamp(0, 100);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ColoredBox(
        color: c.surfaceAlt,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s2,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: AppText('Tiến độ công trình', strong: true),
                  ),
                  AppText('$progress%', tone: AppTone.link, bold: true),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: AppSpace.s2,
                  color: c.primary,
                  backgroundColor: c.border,
                  semanticsLabel: 'Tiến độ công trình',
                  semanticsValue: '$progress%',
                ),
              ),
              AppText(
                'Ngày ${r.days} · ${r.logs} nhật ký · ${r.total} ảnh',
                size: AppTextSize.small,
                tone: AppTone.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
