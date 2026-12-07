import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_latest.dart';
import 'package:buildmap/features/contractor/widgets/log_photos.dart';
import 'package:buildmap/features/contractor/widgets/project_progress.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Mở xem ảnh: ảnh nào, bắt đầu từ đâu, giờ chụp của nhật ký (null với ảnh dự án).
typedef OpenPhotos = void Function(
  List<NtMedia> media,
  int start,
  DateTime? takenAt,
);

/// Nội dung chi tiết dự án: ảnh bìa, cập nhật mới nhất, tiến độ, ảnh dự án, nhật ký trước đây.
class ProjectDetailBody extends StatelessWidget {
  const ProjectDetailBody({
    super.key,
    required this.controller,
    required this.detail,
    required this.onOpen,
    required this.onPlay,
    required this.onLogMenu,
  });

  final ContractorProjectController controller;
  final NtProjectDetail detail;
  final OpenPhotos onOpen;
  final ValueChanged<NtMedia> onPlay;
  final ValueChanged<NtLog> onLogMenu;

  List<AppPhotoSource> _sources(List<NtMedia> media) => [
    for (final m in media) controller.photo(m.id),
  ];

  @override
  Widget build(BuildContext context) {
    final project = detail.project;
    final latest = controller.latest;
    final projectPhotos = _sources(detail.photos);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        _Cover(project: project, source: controller.cover(project)),
        const SizedBox(height: AppSpace.s4),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              LogLatest(
                log: latest,
                photos: latest == null ? const [] : _sources(latest.photos),
                projectPhotos: projectPhotos,
                onOpen: (i) => onOpen(latest?.photos ?? [], i, latest?.takenAt),
                onOpenProject: (i) => onOpen(detail.photos, i, null),
                onPlay: onPlay,
                onMenu: () {
                  if (latest != null) onLogMenu(latest);
                },
              ),
              ProjectProgress(project: project, days: detail.days),
            ],
          ),
        ),
        if (latest != null && projectPhotos.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s4),
          AppCard(
            title: 'Ảnh dự án',
            child: LogMosaic(
              photos: projectPhotos,
              onOpen: (i) => onOpen(detail.photos, i, null),
            ),
          ),
        ],
        if (detail.logs.length > 1) ...[
          const SizedBox(height: AppSpace.s4),
          AppCard(
            title: 'Nhật ký trước đây',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final log in detail.logs.skip(1)) ...[
                  const Divider(height: 1),
                  LogItem(
                    log: log,
                    photos: _sources(log.photos),
                    onOpen: (i) => onOpen(log.photos, i, log.takenAt),
                    onMenu: () => onLogMenu(log),
                    onPlay: onPlay,
                  ),
                ],
              ],
            ),
          ),
        ],
        if (latest != null)
          const Padding(
            padding: EdgeInsets.only(top: AppSpace.s3),
            child: AppText(
              'Giữ lâu 1 nhật ký để gửi báo cáo cho khách hoặc xoá.',
              size: AppTextSize.caption,
              tone: AppTone.muted,
              align: TextAlign.center,
            ),
          ),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.project, required this.source});

  final NtProject project;
  final AppPhotoSource? source;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppPhoto(source: source, label: 'Ảnh bìa ${project.name}'),
          Positioned(
            left: AppSpace.s3,
            bottom: AppSpace.s3,
            child: AppPill(
              statusLabel(project.status),
              tone: project.isDone ? AppStatusTone.ok : AppStatusTone.done,
              onPhoto: true,
            ),
          ),
        ],
      ),
    ),
  );
}
