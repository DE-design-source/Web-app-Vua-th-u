import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_capture_controller.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_confirm.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_media.dart';
import 'package:buildmap/features/contractor/widgets/nt_capture_stamp.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Màn "Xác nhận nhật ký": ảnh, video vừa chụp, công trình, hạng mục, ghi chú; Chụp tiếp hoặc Tải lên.
class NtCaptureReview extends StatelessWidget {
  const NtCaptureReview({
    super.key,
    required this.controller,
    required this.note,
    required this.noteAnchor,
    required this.onPick,
    required this.onBack,
    required this.onUpload,
  });

  final ContractorCaptureController controller;
  final TextEditingController note;
  final FocusNode noteAnchor;
  final VoidCallback? onPick;
  final VoidCallback onBack;
  final VoidCallback onUpload;

  @override
  Widget build(BuildContext context) {
    final position = controller.location?.position;
    final gps = position == null ? '' : ' · GPS ±${position.accuracy.round()}m';
    final media = controller.mediaLabel;
    final busy = controller.uploading;
    return AppPage(
      title: 'Xác nhận nhật ký',
      subtitle: '${ntReviewClock(DateTime.now())}$gps',
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          NtCaptureMedia(controller: controller),
          NtCaptureConfirm(
            controller: controller,
            note: note,
            noteAnchor: noteAnchor,
            onPick: onPick,
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          if (busy) const AppText('Đang tải nhật ký…', tone: AppTone.muted),
          if (controller.error.isNotEmpty)
            AppAlert(controller.error, tone: AppStatusTone.bad),
          Row(
            spacing: AppSpace.s2,
            children: [
              AppButton(
                label: 'Chụp tiếp',
                icon: AppIcons.camera,
                variant: AppButtonVariant.secondary,
                expand: false,
                onPressed: busy ? null : onBack,
              ),
              Expanded(
                child: AppButton(
                  label: media.isEmpty ? 'Tải lên' : 'Tải lên $media',
                  icon: AppIcons.upload,
                  loading: busy,
                  onPressed: controller.hasMedia ? onUpload : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
