import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/appraisal_repository.dart';
import 'package:buildmap/features/appraisal/widgets/appraisal_photos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh CTV đã chụp, ảnh thẩm định viên chụp tại công trình và nút chụp ảnh thẩm định (30/12/2026).
class AppraisalPhotoSections extends StatelessWidget {
  const AppraisalPhotoSections({
    super.key,
    required this.detail,
    required this.repository,
    this.onCapture,
  });

  final AppraisalProjectDetailModel detail;
  final AppraisalRepository repository;

  /// Mở màn chụp cho công trình này; null thì ẩn nút.
  final VoidCallback? onCapture;

  @override
  Widget build(BuildContext context) {
    final mine = detail.appraiserPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          'Ảnh công trình',
          trailing: '${detail.photos.length} ảnh',
        ),
        const SizedBox(height: AppSpace.s3),
        AppraisalPhotoGrid(photos: detail.photos, repository: repository),
        if (mine.isNotEmpty || onCapture != null) ...[
          const SizedBox(height: AppSpace.s6),
          AppSectionHeader('Ảnh thẩm định', trailing: '${mine.length} ảnh'),
          const SizedBox(height: AppSpace.s3),
          if (mine.isNotEmpty) ...[
            AppraisalPhotoGrid(photos: mine, repository: repository),
            const SizedBox(height: AppSpace.s3),
          ],
          if (onCapture case final capture?)
            AppButton(
              label: 'Chụp ảnh thẩm định',
              icon: AppIcons.camera,
              variant: AppButtonVariant.secondary,
              onPressed: capture,
            ),
        ],
      ],
    );
  }
}
