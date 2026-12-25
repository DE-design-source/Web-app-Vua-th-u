import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_row.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Icon riêng của màn quét quanh tôi.
abstract final class NearbyIcons {
  static const IconData directions = Icons.directions_outlined;
}

/// Chi tiết công trình đang chọn: ảnh, địa chỉ, nhà thầu, 3 ô số liệu, "Thẩm định" và "Chỉ đường".
class NearbyDetail extends StatelessWidget {
  const NearbyDetail({
    super.key,
    required this.project,
    required this.cover,
    required this.distance,
    required this.onClose,
    required this.onAppraise,
    required this.onDirections,
  });

  final AppraisalProjectModel project;
  final AppPhotoSource? cover;

  /// Đã định dạng, vd "320 m"; rỗng khi không biết.
  final String distance;
  final VoidCallback onClose;
  final VoidCallback onAppraise;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s4,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s3,
        children: [
          NearbyThumb(project: project, cover: cover),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  nearbyAddress(project),
                  size: AppTextSize.large,
                  bold: true,
                  maxLines: 2,
                ),
                if (project.contractorName.isNotEmpty)
                  AppText(
                    project.contractorName,
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                    maxLines: 1,
                  ),
              ],
            ),
          ),
          AppIconButton(
            icon: AppIcons.close,
            label: 'Đóng',
            onPressed: onClose,
          ),
        ],
      ),
      Row(
        spacing: AppSpace.s2,
        children: [
          Expanded(
            child: _Stat(
              label: 'Cách bạn',
              value: distance.isEmpty ? '–' : distance,
            ),
          ),
          Expanded(
            child: _Stat(label: 'Ảnh', value: '${project.photos}'),
          ),
          Expanded(
            child: _Stat(label: 'Phiếu', value: nearbyScoreLabel(project)),
          ),
        ],
      ),
      Row(
        spacing: AppSpace.s3,
        children: [
          Expanded(
            child: AppButton(label: 'Thẩm định', onPressed: onAppraise),
          ),
          Expanded(
            child: AppButton(
              label: 'Chỉ đường',
              icon: NearbyIcons.directions,
              variant: AppButtonVariant.outline,
              onPressed: onDirections,
            ),
          ),
        ],
      ),
    ],
  );
}

/// Ô số liệu nền xám nhạt: nhãn nhỏ trên, giá trị đậm dưới.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.of(context).surfaceAlt,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s3,
        vertical: AppSpace.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(label, size: AppTextSize.caption, tone: AppTone.muted),
          AppText(value, bold: true, maxLines: 1),
        ],
      ),
    ),
  );
}
