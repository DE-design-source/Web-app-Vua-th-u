import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/dossier_detail_model.dart';
import 'package:buildmap/shared/ui/app_detail_media.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// 714 KB, 1,2 MB (dấu phẩy thập phân như formatDistance).
String videoSizeText(int bytes) => bytes < 1048576
    ? '${(bytes / 1024).round()} KB'
    : '${(bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',')} MB';

/// "Video công trình · n": video đã nộp từ trước khi bỏ quay video (29/12/2026), chỉ xem.
class DossierVideos extends StatelessWidget {
  const DossierVideos({super.key, required this.videos, required this.onPlay});

  final List<DossierVideoModel> videos;
  final void Function(DossierVideoModel video) onPlay;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: [
      AppSectionHeader('Video công trình · ${videos.length}', small: true),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: AppSpace.s2,
          crossAxisSpacing: AppSpace.s2,
        ),
        itemCount: videos.length,
        itemBuilder: (context, index) {
          final video = videos[index];
          return AppVideoTile(
            label: '${index + 1} · ${videoSizeText(video.size)}',
            playLabel: 'Phát video ${index + 1}',
            onPlay: () => onPlay(video),
          );
        },
      ),
    ],
  );
}
