import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hộp "Tiến độ công trình": thanh %, số ngày, nhật ký, ảnh (video của nhật ký cũ nếu có).
class ProjectProgress extends StatelessWidget {
  const ProjectProgress({super.key, required this.project, required this.days});

  final NtProject project;
  final int days;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final done = project.isDone;
    final progress = done ? 100 : project.progress.clamp(0, 100);
    return Material(
      color: c.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Row(
              children: [
                const Expanded(
                  child: AppText(
                    'Tiến độ công trình',
                    size: AppTextSize.small,
                    bold: true,
                  ),
                ),
                AppText(
                  done ? 'Đã hoàn thành' : '$progress%',
                  size: AppTextSize.small,
                  tone: AppTone.primary,
                  bold: true,
                ),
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
            Row(
              children: [
                _Stat(value: days, label: 'Ngày'),
                _Stat(value: project.logs, label: 'Nhật ký'),
                _Stat(value: project.photos, label: 'Ảnh'),
                // Video chỉ còn ở nhật ký cũ (app không quay video từ 29/12/2026).
                if (project.videos > 0)
                  _Stat(value: project.videos, label: 'Video'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        AppText(formatNumber(value), size: AppTextSize.large, bold: true),
        AppText(label, size: AppTextSize.caption, tone: AppTone.muted),
      ],
    ),
  );
}
