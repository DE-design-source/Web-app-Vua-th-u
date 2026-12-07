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
      spacing: AppSpace.s4,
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

/// Thẻ dự án: ảnh bìa, tình trạng, tên, địa chỉ, số ảnh, số ngày.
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

  @override
  Widget build(BuildContext context) {
    final street = project.address.split(',').first.trim();
    return Semantics(
      label: 'Mở dự án ${project.name}',
      button: true,
      child: AppCoverCard(
        cover: AppPhoto(source: cover, label: 'Ảnh bìa ${project.name}'),
        onTap: onTap,
        topLeft: AppPill(
          statusLabel(project.status),
          tone: project.isDone ? AppStatusTone.ok : AppStatusTone.draft,
          onPhoto: true,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(project.name, bold: true, maxLines: 1),
            if (street.isNotEmpty)
              AppText(
                street,
                size: AppTextSize.caption,
                tone: AppTone.muted,
                maxLines: 1,
              ),
            AppText(
              '${formatNumber(project.photos)} ảnh · ${formatNumber(days)} ngày',
              size: AppTextSize.caption,
              tone: AppTone.muted,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}
