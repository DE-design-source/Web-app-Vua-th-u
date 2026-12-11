import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ công ty ở Trang chủ (thiết kế "App - Trang chủ Nhà thầu"): chữ viết tắt, tên,
/// nhãn xác minh và khu vực; ô số liệu, Đăng dự án / Báo cáo KH xếp dọc.
class HomeCompanyCard extends StatelessWidget {
  const HomeCompanyCard({
    super.key,
    required this.company,
    required this.profile,
    required this.stats,
    required this.onNewProject,
    required this.onReport,
  });

  final String company;
  final NtProfile profile;
  final NtStats stats;
  final VoidCallback onNewProject;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        Row(
          spacing: AppSpace.s3,
          children: [
            _Monogram(companyInitials(company)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  AppText(
                    company.isNotEmpty
                        ? displayCompanyName(company)
                        : 'Công ty của bạn',
                    size: AppTextSize.large,
                    bold: true,
                    maxLines: 2,
                  ),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s1,
                    children: [
                      if (profile.verified)
                        const AppPill(
                          'Đã xác minh',
                          tone: AppStatusTone.warn,
                          icon: AccountIcons.verified,
                        ),
                      if (profile.regions.isNotEmpty)
                        AppPill(profile.regions, icon: AppIcons.place),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              Expanded(
                child: _Stats(
                  projects: stats.projects + stats.sites,
                  views: stats.views,
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: AppSpace.s2,
                  children: [
                    AppButton(
                      label: 'Đăng dự án',
                      icon: AppIcons.add,
                      compact: true,
                      onPressed: onNewProject,
                    ),
                    AppButton(
                      label: 'Báo cáo KH',
                      icon: AppIcons.payout,
                      variant: AppButtonVariant.outline,
                      compact: true,
                      onPressed: onReport,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Ô vuông nền xanh nhạt, chữ viết tắt màu xanh.
class _Monogram extends StatelessWidget {
  const _Monogram(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ColoredBox(
        color: c.primaryTint,
        child: SizedBox.square(
          dimension: AppSize.header,
          child: Center(
            child: AppText(
              text,
              size: AppTextSize.large,
              tone: AppTone.link,
              bold: true,
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô nền xám: số dự án | lượt xem.
class _Stats extends StatelessWidget {
  const _Stats({required this.projects, required this.views});

  final int projects;
  final int views;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: ColoredBox(
      color: AppColors.of(context).surfaceAlt,
      child: Row(
        children: [
          for (final (value, label) in [
            (projects, 'Dự án'),
            (views, 'Lượt xem'),
          ])
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppText(
                    formatNumber(value),
                    size: AppTextSize.title,
                    bold: true,
                    maxLines: 1,
                  ),
                  AppText(
                    label,
                    size: AppTextSize.caption,
                    tone: AppTone.muted,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
