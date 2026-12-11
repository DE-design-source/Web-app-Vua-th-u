import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Đáy màn xác nhận: bước đang tải, tổng kết AI, lỗi, "Chụp tiếp" và "Tải lên".
class CaptureReviewFooter extends StatelessWidget {
  const CaptureReviewFooter({
    super.key,
    required this.controller,
    required this.uploadLabel,
    required this.onBack,
    required this.onUpload,
  });

  final CaptureController controller;
  final String uploadLabel;
  final VoidCallback onBack;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final idle = !controller.uploading;
    final sum =
        controller.checks?.tally([for (final s in controller.shots) s.name]) ??
        '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        if (controller.step.isNotEmpty)
          AppText(
            controller.step,
            size: AppTextSize.small,
            tone: AppTone.muted,
          ),
        if (sum.isNotEmpty)
          AppCallout(
            title: 'AI: $sum',
            message: 'Ảnh chưa đạt không được tính, bấm "chụp lại?" hoặc thùng rác để bỏ rồi chụp lại.',
            icon: AppIcons.sparkle,
          ),
        if (controller.error.isNotEmpty)
          AppAlert(controller.error, tone: AppStatusTone.bad),
        Row(
          spacing: AppSpace.s2,
          children: [
            Expanded(
              child: AppButton(
                label: 'Chụp tiếp',
                icon: AppIcons.camera,
                variant: AppButtonVariant.secondary,
                onPressed: idle ? onBack : null,
              ),
            ),
            Expanded(
              flex: 2,
              child: AppButton(
                label: uploadLabel,
                icon: AppIcons.upload,
                variant: AppButtonVariant.accent,
                loading: controller.uploading,
                onPressed: idle && controller.hasMedia ? onUpload : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
