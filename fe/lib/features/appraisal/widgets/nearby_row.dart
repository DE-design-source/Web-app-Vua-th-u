import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// "Chưa có địa chỉ" khi công trình không có địa chỉ.
String nearbyAddress(AppraisalProjectModel project) =>
    project.address.isEmpty ? 'Chưa có địa chỉ' : project.address;

String nearbyScoreLabel(AppraisalProjectModel project) =>
    project.isAppraised ? 'Đã chấm' : 'Chưa chấm';

/// Ảnh bìa vuông 44 bo góc.
class NearbyThumb extends StatelessWidget {
  const NearbyThumb({super.key, required this.project, required this.cover});

  final AppraisalProjectModel project;
  final AppPhotoSource? cover;

  static const double size = AppSize.controlSm + AppSpace.s1;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.sm),
    child: SizedBox.square(
      dimension: size,
      child: AppPhoto(source: cover, label: 'Ảnh bìa ${project.code}'),
    ),
  );
}

/// Một dòng công trình gần đây: ảnh, địa chỉ, nhà thầu · phiếu, khoảng cách bên phải.
class NearbyRow extends StatelessWidget {
  const NearbyRow({
    super.key,
    required this.project,
    required this.cover,
    required this.distance,
    required this.onTap,
  });

  final AppraisalProjectModel project;
  final AppPhotoSource? cover;

  /// Đã định dạng, vd "320 m"; rỗng khi không biết.
  final String distance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
      child: Row(
        spacing: AppSpace.s3,
        children: [
          NearbyThumb(project: project, cover: cover),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(nearbyAddress(project), strong: true, maxLines: 1),
                AppText(
                  [
                    if (project.contractorName.isNotEmpty)
                      project.contractorName,
                    nearbyScoreLabel(project),
                  ].join(' · '),
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          if (distance.isNotEmpty)
            AppText(distance, bold: true, tone: AppTone.primary),
        ],
      ),
    ),
  );
}
