import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh dưới chi tiết dự án: "Chia sẻ" | "Chụp nhật ký hôm nay" (ẩn khi đã hoàn thành).
class ProjectDetailBar extends StatelessWidget {
  const ProjectDetailBar({
    super.key,
    required this.done,
    required this.onShare,
    required this.onCapture,
  });

  final bool done;
  final VoidCallback onShare;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final share = AppButton(
      label: 'Chia sẻ',
      icon: ProjectIcons.share,
      variant: AppButtonVariant.secondary,
      expand: done,
      onPressed: onShare,
    );
    if (done) return share;
    return Row(
      spacing: AppSpace.s3,
      children: [
        share,
        Expanded(
          child: AppButton(
            label: 'Chụp nhật ký hôm nay',
            icon: AppIcons.camera,
            variant: AppButtonVariant.accent,
            onPressed: onCapture,
          ),
        ),
      ],
    );
  }
}
