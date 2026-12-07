import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/log_item.dart';
import 'package:buildmap/features/contractor/widgets/log_photos.dart';
import 'package:buildmap/features/contractor/widgets/log_videos.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khối "CẬP NHẬT MỚI NHẤT": giờ chụp, GPS, ảnh ghép, ghi chú, video.
/// Chưa có nhật ký: hiện "ẢNH DỰ ÁN" nếu dự án có ảnh, không thì lời nhắc chụp.
class LogLatest extends StatelessWidget {
  const LogLatest({
    super.key,
    required this.log,
    required this.photos,
    required this.projectPhotos,
    required this.onOpen,
    required this.onOpenProject,
    required this.onPlay,
    required this.onMenu,
  });

  final NtLog? log;

  /// Ảnh của [log].
  final List<AppPhotoSource> photos;
  final List<AppPhotoSource> projectPhotos;
  final ValueChanged<int> onOpen;
  final ValueChanged<int> onOpenProject;
  final ValueChanged<NtMedia> onPlay;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final latest = log;
    if (latest == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          _Heading(projectPhotos.isEmpty ? 'CẬP NHẬT MỚI NHẤT' : 'ẢNH DỰ ÁN'),
          if (projectPhotos.isEmpty)
            const AppText(
              'Chưa có nhật ký. Bấm "Chụp nhật ký hôm nay" để bắt đầu.',
              tone: AppTone.muted,
            )
          else
            LogMosaic(photos: projectPhotos, onOpen: onOpenProject),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        Row(
          children: [
            const Expanded(child: _Heading('CẬP NHẬT MỚI NHẤT')),
            AppIconButton(
              icon: ProjectIcons.more,
              label: 'Tùy chọn nhật ký ${logDay(latest.takenAt)}',
              onPressed: onMenu,
            ),
          ],
        ),
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: AppText(
                logFullTime(latest.takenAt),
                size: AppTextSize.small,
                tone: AppTone.muted,
              ),
            ),
            if (latest.hasGps) const AppPill('GPS', tone: AppStatusTone.ok),
          ],
        ),
        if (latest.address.isNotEmpty)
          AppText(
            latest.address,
            size: AppTextSize.caption,
            tone: AppTone.muted,
            maxLines: 2,
          ),
        LogMosaic(photos: photos, onOpen: onOpen),
        if (latest.note.isNotEmpty) AppText('“${latest.note}”'),
        LogVideos(videos: latest.videos, onPlay: onPlay),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => AppText(
    text,
    size: AppTextSize.caption,
    tone: AppTone.primary,
    bold: true,
  );
}
