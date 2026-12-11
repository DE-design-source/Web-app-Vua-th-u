import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/photo_check_controller.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:material_ui/material_ui.dart';

/// Dải ảnh, video chờ tải (nền trong suốt); chạm vào để bỏ.
class CaptureShots extends StatelessWidget {
  const CaptureShots({super.key, required this.controller});

  final CaptureController controller;

  Future<void> _onRemove(BuildContext context, int index) async {
    final shot = controller.shots[index];
    final remove = await showAppConfirmDialog(
      context,
      title: 'Bỏ ảnh ${index + 1}?',
      message: 'Ảnh này sẽ không được tải lên.',
      confirmLabel: 'Bỏ ảnh',
    );
    final at = controller.shots.indexOf(shot);
    if (remove && at >= 0) controller.removeAt(at);
  }

  Future<void> _onRemoveVideo(BuildContext context, int index) async {
    final video = controller.videos[index];
    final remove = await showAppConfirmDialog(
      context,
      title: 'Bỏ video ${index + 1}?',
      message: 'Video này sẽ không được tải lên.',
      confirmLabel: 'Bỏ video',
    );
    final at = controller.videos.indexOf(video);
    if (remove && at >= 0) controller.removeVideoAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final videos = controller.videos;
    if (shots.isEmpty && videos.isEmpty) return const SizedBox.shrink();
    final idle = !controller.uploading;
    return SizedBox(
      height: AppSize.thumb + AppSpace.s6,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(AppSpace.s3),
        itemCount: shots.length + videos.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s2),
        itemBuilder: (context, index) {
          if (index >= shots.length) {
            final i = index - shots.length;
            return AppCameraVideoTile(
              label: videoSizeText(videos[i].bytes.length),
              semanticLabel: 'Video ${i + 1}, chạm để bỏ',
              onTap: idle ? () => _onRemoveVideo(context, i) : null,
            );
          }
          final shot = shots[index];
          final check = controller.checks?[shot.name];
          return AppPhotoTile(
            photo: AppPhoto(bytes: shot.bytes, label: 'Ảnh ${index + 1}'),
            problem: check?.state == PhotoCheckState.bad,
            badge: shot.position == null ? null : AppIcons.location,
            onTap: idle ? () => _onRemove(context, index) : null,
          );
        },
      ),
    );
  }
}
