import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ công ty đầu màn Dự án: chữ viết tắt, tên, khu vực, số dự án, nhật ký.
class ProjectCompanyCard extends StatelessWidget {
  const ProjectCompanyCard({
    super.key,
    required this.company,
    required this.regions,
    required this.projects,
    required this.logs,
  });

  final String company;
  final String regions;
  final int projects;
  final int logs;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final role = ['Nhà thầu xây dựng', if (regions.isNotEmpty) regions];
    return AppCard(
      child: Row(
        spacing: AppSpace.s3,
        children: [
          Material(
            color: c.brand,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: SizedBox.square(
              dimension: AppSize.control,
              child: Center(
                child: AppText(
                  company.isEmpty ? 'NT' : coInitials(company),
                  tone: AppTone.accent,
                  bold: true,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  company.isEmpty ? 'Công ty của bạn' : company,
                  bold: true,
                  maxLines: 2,
                ),
                AppText(
                  role.join(' · '),
                  size: AppTextSize.caption,
                  tone: AppTone.muted,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          _Stat(value: projects, label: 'Dự án'),
          _Stat(value: logs, label: 'Nhật ký'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      AppText(formatNumber(value), size: AppTextSize.large, bold: true),
      AppText(label, size: AppTextSize.caption, tone: AppTone.muted),
    ],
  );
}
