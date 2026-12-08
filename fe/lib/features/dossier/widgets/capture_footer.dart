import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/dossier/capture_controller.dart';
import 'package:buildmap/features/dossier/widgets/capture_shots.dart';
import 'package:buildmap/features/dossier/widgets/capture_stamp.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_progress.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh vạch: mỗi vạch một ảnh, ít nhất bằng số ảnh tối thiểu; ảnh vừa chụp màu vàng.
class CaptureProgress extends StatelessWidget {
  const CaptureProgress({super.key, required this.controller});

  final CaptureController controller;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final taken = controller.shots.length;
    final total = taken > controller.minPhotos ? taken : controller.minPhotos;
    return AppSegmentBar(
      total: total,
      filled: taken,
      colors: [
        for (var i = 0; i < taken; i++) i == taken - 1 ? c.accent : c.primary,
      ],
    );
  }
}

/// Đáy khung ngắm: lỗi tải lên, dòng in lên ảnh, thanh vạch số ảnh và dải ảnh đã chụp.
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
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: CaptureProgress(controller: controller),
      ),
      CaptureShots(controller: controller),
    ],
  );
}
