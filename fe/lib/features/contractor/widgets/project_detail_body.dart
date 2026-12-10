import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_project_controller.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_latest.dart';
import 'package:buildmap/features/contractor/widgets/log_photos.dart';
import 'package:buildmap/features/contractor/widgets/project_progress.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Mở xem ảnh: ảnh nào, bắt đầu từ đâu, nhật ký chứa ảnh (null với ảnh dự án).
typedef OpenPhotos = void Function(List<NtMedia> media, int start, NtLog? log);

/// Nội dung chi tiết dự án (dưới ảnh bìa): cập nhật mới nhất, tiến độ, ảnh dự án, nhật ký trước đây.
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
      padding: EdgeInsets.zero,
      children: [
        _Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              LogLatest(
                log: latest,
                photos: latest == null ? const [] : _sources(latest.photos),
                projectPhotos: projectPhotos,
                onOpen: (i) => onOpen(latest?.photos ?? [], i, latest),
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
          const SizedBox(height: AppSpace.s2),
          _Section(
            title: 'Ảnh dự án',
            child: LogMosaic(
              photos: projectPhotos,
              onOpen: (i) => onOpen(detail.photos, i, null),
            ),
          ),
        ],
        if (detail.logs.length > 1) ...[
          const SizedBox(height: AppSpace.s2),
          _Section(
            title: 'Nhật ký trước đây',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final log in detail.logs.skip(1)) ...[
                  const Divider(height: 1),
                  LogItem(
                    log: log,
                    photos: _sources(log.photos),
                    onOpen: (i) => onOpen(log.photos, i, log),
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
            padding: EdgeInsets.all(AppSpace.s3),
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

/// Khối nền trắng tràn ngang, cách nhau bằng dải nền trang.
class _Section extends StatelessWidget {
  const _Section({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.of(context).surface,
    child: Padding(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          if (title case final t?)
            AppText(t, size: AppTextSize.large, bold: true),
          child,
        ],
      ),
    ),
  );
}
