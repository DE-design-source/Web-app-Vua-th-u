import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_shots.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Đáy khung ngắm: lỗi tải lên, dòng in lên ảnh và dải ảnh đã chụp.
class CaptureFooter extends StatelessWidget {
  const CaptureFooter({
    super.key,
    required this.controller,
    required this.showStamp,
  });

  final CaptureController controller;
  final bool showStamp;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (controller.error.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
          child: AppAlert(controller.error, tone: AppStatusTone.bad),
        ),
      if (showStamp) CaptureStamp(controller: controller),
      CaptureShots(controller: controller),
    ],
  );
}
