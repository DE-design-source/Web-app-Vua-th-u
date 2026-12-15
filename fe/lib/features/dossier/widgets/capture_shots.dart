import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_save_button.dart';
import 'package:buildmap/features/dossier/widgets/dossier_videos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tấm dưới xem ảnh, video chờ tải: chạm để bỏ, hoặc chọn thêm ảnh từ máy ([onPick] null là đã đủ).
Future<void> showCaptureShots(
  BuildContext context,
  CaptureController controller,
  VoidCallback? onPick,
) => showAppBottomSheet<void>(
  context,
  builder: (context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText('Ảnh, video đã chụp', size: AppTextSize.title),
        const AppText('Chạm vào ảnh để bỏ.', tone: AppTone.muted),
        CaptureShots(controller: controller),
        CaptureSaveButton(
          photos: [
            for (final s in controller.shots) (name: s.name, bytes: s.bytes),
          ],
        ),
        AppButton(
          label: 'Chọn ảnh từ máy',
          icon: AppIcons.image,
          variant: AppButtonVariant.secondary,
          onPressed: onPick == null || controller.full
              ? null
              : () {
                  Navigator.pop(context);
                  onPick();
                },
        ),
      ],
    ),
  ),
);

/// Lưới ảnh, video chờ tải; ảnh máy chủ báo lỗi có viền cảnh báo; chạm vào để bỏ.
class CaptureShots extends StatelessWidget {
  const CaptureShots({super.key, required this.controller});

  final CaptureController controller;

  Future<void> _onRemove(BuildContext context, int index) async {
    final shot = controller.shots[index];
    final problem = controller.problemOf(shot);
    final remove = await showAppConfirmDialog(
      context,
      title: 'Bỏ ảnh ${index + 1}?',
      message: problem.isEmpty
          ? 'Ảnh này sẽ không được tải lên.'
          : 'Lỗi của ảnh: $problem.\nBỏ ảnh này rồi chụp lại để được tính.',
      confirmLabel: 'Bỏ ảnh',
    );
    final at = controller.shots.indexOf(shot);
    if (!remove || at < 0) return;
    controller.removeAt(at);
    if (context.mounted) showAppSuccess(context, 'Đã bỏ ảnh ${index + 1}.');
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
    if (!remove || at < 0) return;
    controller.removeVideoAt(at);
    if (context.mounted) showAppSuccess(context, 'Đã bỏ video ${index + 1}.');
  }

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    final videos = controller.videos;
    if (shots.isEmpty && videos.isEmpty) return const SizedBox.shrink();
    final idle = !controller.uploading;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: AppSize.thumb + AppSpace.s8,
        mainAxisSpacing: AppSpace.s2,
        crossAxisSpacing: AppSpace.s2,
      ),
      itemCount: shots.length + videos.length,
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
        return AppPhotoTile(
          photo: AppPhoto(bytes: shot.bytes, label: 'Ảnh ${index + 1}'),
          problem: controller.hasProblem(shot),
          badge: shot.position == null ? null : AppIcons.location,
          onTap: idle ? () => _onRemove(context, index) : null,
        );
      },
    );
  }
}
