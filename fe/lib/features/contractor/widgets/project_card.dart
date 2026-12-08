import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_home_cover_card.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Lưới 2 cột thẻ dự án.
class ProjectGrid extends StatelessWidget {
  const ProjectGrid({
    super.key,
    required this.projects,
    required this.cover,
    required this.onOpen,
  });

  final List<NtProject> projects;
  final AppPhotoSource? Function(NtProject project) cover;
  final ValueChanged<NtProject> onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      spacing: AppSpace.s3,
      children: [
        for (var i = 0; i < projects.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s3,
            children: [
              for (final k in [i, i + 1])
                Expanded(
                  child: k < projects.length
                      ? ProjectCard(
                          project: projects[k],
                          cover: cover(projects[k]),
                          days: daysOf(projects[k], now),
                          onTap: () => onOpen(projects[k]),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

/// Thẻ dự án: ảnh bìa 4:3, tình trạng, số ảnh, tên, khu vực, số ngày, thanh tiến độ.
class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.project,
    required this.cover,
    required this.days,
    required this.onTap,
  });

  final NtProject project;
  final AppPhotoSource? cover;
  final int days;
  final VoidCallback onTap;

  String get _area {
    if (project.ward.isNotEmpty) return project.ward;
    if (project.province.isNotEmpty) return project.province;
    return project.address.split(',').first.trim();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final done = project.isDone;
    final finished = project.finishedOn;
    final when = done && finished != null
        ? '${toVietnam(finished).year}'
        : '${formatNumber(days)} ngày';
    final progress = done ? 100 : project.progress.clamp(0, 100);
    return Semantics(
      label: 'Mở dự án ${project.name}',
      button: true,
      child: AppCoverCard(
        framed: true,
        aspectRatio: 4 / 3,
        cover: AppPhoto(source: cover, label: 'Ảnh bìa ${project.name}'),
        onTap: onTap,
        topLeft: AppPill(
          statusLabel(project.status),
          tone: done ? AppStatusTone.ok : AppStatusTone.done,
          solid: true,
        ),
        bottomRight: AppPill(
          '${formatNumber(project.photos)} ảnh',
          solid: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s1,
          children: [
            AppText(project.name, bold: true, maxLines: 1),
            AppText(
              [if (_area.isNotEmpty) _area, when].join(' · '),
              size: AppTextSize.caption,
              tone: AppTone.muted,
              maxLines: 1,
            ),
            const SizedBox(height: AppSpace.s1),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: LinearProgressIndicator(
                value: progress / 100,
                minHeight: AppSpace.s1,
                color: done ? c.success : c.primary,
                backgroundColor: c.border,
                semanticsLabel: 'Tiến độ ${project.name}',
                semanticsValue: '$progress%',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
