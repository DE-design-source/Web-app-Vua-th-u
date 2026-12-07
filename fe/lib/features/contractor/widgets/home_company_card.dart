import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Dòng phụ dưới tên công ty: đánh giá, số năm kinh nghiệm.
String companyFacts(NtProfile profile) {
  final parts = [
    if (profile.reviews > 0)
      '★ ${formatDecimal(profile.rating)} · '
          '${formatNumber(profile.reviews)} đánh giá',
    if (profile.years > 0) '${formatNumber(profile.years)} năm KN',
  ];
  return parts.isEmpty
      ? 'Cập nhật hồ sơ công ty ở Tài khoản'
      : parts.join(' · ');
}

/// Thẻ công ty ở Trang chủ: tên, xác minh, chuyên môn, số liệu, Đăng dự án / Báo cáo KH.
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
      spacing: AppSpace.s3,
      children: [
        Row(
          spacing: AppSpace.s3,
          children: [
            AppAvatar(company),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  AppText(
                    company.isNotEmpty ? company : 'Công ty của bạn',
                    size: AppTextSize.large,
                    bold: true,
                  ),
                  AppText(
                    companyFacts(profile),
                    size: AppTextSize.caption,
                    tone: AppTone.muted,
                  ),
                  if (profile.verified)
                    const AppPill(
                      'Đã xác minh',
                      tone: AppStatusTone.ok,
                      icon: AppIcons.shield,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (profile.specialties.isNotEmpty || profile.regions.isNotEmpty)
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (final s in profile.specialties)
                AppBadge(s, tone: AppStatusTone.done),
              if (profile.regions.isNotEmpty) AppBadge(profile.regions),
            ],
          ),
        AppStatBar([
          AppStat('Dự án', formatNumber(stats.projects + stats.sites)),
          AppStat('Nhật ký', formatNumber(stats.logs)),
          AppStat('Lượt xem', formatNumber(stats.views)),
        ]),
        Row(
          spacing: AppSpace.s3,
          children: [
            Expanded(
              child: AppButton(
                label: 'Đăng dự án',
                icon: AppIcons.add,
                onPressed: onNewProject,
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Báo cáo KH',
                icon: AppIcons.payout,
                variant: AppButtonVariant.secondary,
                onPressed: onReport,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
