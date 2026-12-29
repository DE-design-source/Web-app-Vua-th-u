import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_save_button.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Tấm dưới xem ảnh chờ tải: chạm để bỏ.
Future<void> showCaptureShots(
  BuildContext context,
  CaptureController controller,
) => showAppBottomSheet<void>(
  context,
  builder: (context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        const AppText('Ảnh đã chụp', size: AppTextSize.title),
        const AppText('Chạm vào ảnh để bỏ.', tone: AppTone.muted),
        CaptureShots(controller: controller),
        CaptureSaveButton(
          photos: [
            for (final s in controller.shots) (name: s.name, bytes: s.bytes),
          ],
        ),
      ],
    ),
  ),
);

/// Lưới ảnh chờ tải; ảnh máy chủ báo lỗi có viền cảnh báo; chạm vào để bỏ.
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

  @override
  Widget build(BuildContext context) {
    final shots = controller.shots;
    if (shots.isEmpty) return const SizedBox.shrink();
    final idle = !controller.busy;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: AppSize.thumb + AppSpace.s8,
        mainAxisSpacing: AppSpace.s2,
        crossAxisSpacing: AppSpace.s2,
      ),
      itemCount: shots.length,
      itemBuilder: (context, index) {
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
