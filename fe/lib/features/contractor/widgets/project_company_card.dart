import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ công ty đầu màn Dự án: chữ viết tắt, tên, dấu xác minh, khu vực;
/// dưới là số dự án, số nhật ký và nút "Chia sẻ".
class ProjectCompanyCard extends StatelessWidget {
  const ProjectCompanyCard({
    super.key,
    required this.company,
    required this.regions,
    required this.projects,
    required this.logs,
    this.verified = false,
    this.onShare,
  });

  final String company;
  final String regions;
  final int projects;
  final int logs;
  final bool verified;

  /// Null thì nút "Chia sẻ" bị khoá.
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final role = ['Nhà thầu xây dựng', if (regions.isNotEmpty) regions];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            spacing: AppSpace.s3,
            children: [
              Material(
                color: c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: BorderSide(color: c.text, width: 2),
                ),
                child: SizedBox.square(
                  dimension: AppSize.control,
                  child: Center(
                    child: AppText(
                      company.isEmpty ? 'NT' : companyInitials(company),
                      size: AppTextSize.large,
                      bold: true,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: AppSpace.s1,
                      children: [
                        Flexible(
                          child: AppText(
                            company.isEmpty
                                ? 'Công ty của bạn'
                                : displayCompanyName(company),
                            size: AppTextSize.title,
                            bold: true,
                            maxLines: 2,
                          ),
                        ),
                        if (verified)
                          Icon(
                            ProjectIcons.verified,
                            size: AppFont.md,
                            color: c.primary,
                            semanticLabel: 'Đã xác minh',
                          ),
                      ],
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
            ],
          ),
          const Divider(height: 1),
          Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(
                child: _Stat(value: projects, label: 'Dự án'),
              ),
              Expanded(
                child: _Stat(value: logs, label: 'Nhật ký'),
              ),
              AppButton(
                label: 'Chia sẻ',
                icon: ProjectIcons.share,
                variant: AppButtonVariant.accent,
                expand: false,
                onPressed: onShare,
              ),
            ],
          ),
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
