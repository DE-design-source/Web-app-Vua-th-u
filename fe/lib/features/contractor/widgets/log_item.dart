import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/log_photos.dart';
import 'package:buildmap/features/contractor/widgets/log_videos.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const List<String> _weekdays = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ Nhật',
];

/// "Thứ Sáu, 04/12/2026 · 17:30" (giờ Việt Nam).
String logFullTime(DateTime value) {
  final t = toVietnam(value);
  return '${_weekdays[t.weekday - 1]}, '
      '${DateFormat('dd/MM/yyyy · HH:mm').format(t)}';
}

/// "04/12"
String logDay(DateTime value) => DateFormat('dd/MM').format(toVietnam(value));

/// Một dòng "Nhật ký trước đây": ngày, việc đã làm, GPS, 3 ảnh nhỏ, video.
/// Bấm xem ảnh; giữ lâu hoặc nút "..." để gửi báo cáo / xoá.
class LogItem extends StatelessWidget {
  const LogItem({
    super.key,
    required this.log,
    required this.photos,
    required this.onOpen,
    required this.onMenu,
    required this.onPlay,
  });

  final NtLog log;
  final List<AppPhotoSource> photos;
  final ValueChanged<int> onOpen;
  final VoidCallback onMenu;
  final ValueChanged<NtMedia> onPlay;

  @override
  Widget build(BuildContext context) {
    final day = logDay(log.takenAt);
    final place = [
      DateFormat('HH:mm').format(toVietnam(log.takenAt)),
      if (log.address.isNotEmpty) log.address,
    ].join(' · ');
    return InkWell(
      onTap: photos.isEmpty ? onMenu : () => onOpen(0),
      onLongPress: onMenu,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Row(
              spacing: AppSpace.s2,
              children: [
                AppText(day, size: AppTextSize.large, bold: true),
                Expanded(
                  child: AppText(
                    log.note.isNotEmpty ? log.note : 'Nhật ký thi công',
                    strong: true,
                    maxLines: 2,
                  ),
                ),
                if (log.hasGps) const AppPill('GPS', tone: AppStatusTone.ok),
                AppIconButton(
                  icon: ProjectIcons.more,
                  label: 'Tùy chọn nhật ký $day',
                  onPressed: onMenu,
                ),
                Icon(
                  AppIcons.next,
                  size: AppSize.icon,
                  color: AppColors.of(context).textSubtle,
                ),
              ],
            ),
            AppText(
              place,
              size: AppTextSize.caption,
              tone: AppTone.muted,
              maxLines: 1,
            ),
            LogThumbs(photos: photos, onOpen: onOpen),
            LogVideos(videos: log.videos, onPlay: onPlay),
          ],
        ),
      ),
    );
  }
}
