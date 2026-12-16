import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_home_cover_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ công trình cần thẩm định: ảnh bìa, nhãn "Đã chấm", số ảnh, địa chỉ, tỉnh, giai đoạn.
class AppraisalCard extends StatelessWidget {
  const AppraisalCard({
    super.key,
    required this.project,
    required this.cover,
    required this.onTap,
  });

  final AppraisalProjectModel project;
  final AppPhotoSource? cover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCoverCard(
    onTap: onTap,
    cover: AppPhoto(source: cover, label: 'Ảnh bìa ${project.code}'),
    topLeft: project.isAppraised
        ? const AppPill('Đã chấm', tone: AppStatusTone.ok, onPhoto: true)
        : null,
    topRight: AppPill(
      '${project.photos} ảnh',
      icon: AppIcons.image,
      onPhoto: true,
    ),
    child: AppraisalProjectInfo(project: project),
  );
}

/// Địa chỉ, mã, tỉnh, ngày gửi, giai đoạn, nhà thầu của công trình.
class AppraisalProjectInfo extends StatelessWidget {
  const AppraisalProjectInfo({super.key, required this.project});

  final AppraisalProjectModel project;

  @override
  Widget build(BuildContext context) {
    final at = project.at;
    final contractor = [
      project.contractorName,
      project.contractorPhone,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s1,
      children: [
        AppText(
          project.address.isEmpty ? 'Chưa có địa chỉ' : project.address,
          size: AppTextSize.large,
          bold: true,
          maxLines: 2,
        ),
        AppText(
          [
            project.code,
            if (project.provinceName.isNotEmpty) project.provinceName,
            if (at != null) formatDate(at),
          ].join(' · '),
          size: AppTextSize.small,
          tone: AppTone.muted,
        ),
        if (project.stage.isNotEmpty || project.floors != null)
          AppText(
            [
              if (project.stage.isNotEmpty) '•  ${project.stage}',
              if (project.floors case final floors?) '$floors tầng',
            ].join(' · '),
            size: AppTextSize.small,
            tone: AppTone.info,
            strong: true,
          ),
        if (contractor.isNotEmpty)
          AppText(
            'Nhà thầu: $contractor',
            size: AppTextSize.small,
            tone: AppTone.muted,
            maxLines: 1,
          ),
      ],
    );
  }
}
