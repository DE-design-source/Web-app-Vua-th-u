import 'dart:async';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/home_capture_card.dart';
import 'package:buildmap/features/contractor/widgets/home_company_card.dart';
import 'package:buildmap/features/contractor/widgets/home_project_row.dart';
import 'package:buildmap/features/contractor/widgets/home_site_row.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Số dự án hiện ở Trang chủ; còn lại xem ở tab Dự án.
const int homeProjectLimit = 6;

/// Các việc người dùng bấm ở Trang chủ.
class HomeActions {
  const HomeActions({
    required this.onCapture,
    required this.onOpenProjects,
    required this.onOpenProject,
    required this.onNewProject,
    required this.onReport,
    required this.onClaim,
  });

  final VoidCallback onCapture;
  final VoidCallback onOpenProjects;
  final ValueChanged<int> onOpenProject;
  final VoidCallback onNewProject;
  final VoidCallback onReport;
  final ValueChanged<NtSite> onClaim;
}

/// Nội dung cuộn của Trang chủ, kéo xuống để tải lại.
class HomeBody extends StatelessWidget {
  const HomeBody({
    super.key,
    required this.controller,
    required this.repo,
    required this.now,
    required this.actions,
  });

  final ContractorHomeController controller;
  final ContractorRepository repo;
  final DateTime now;
  final HomeActions actions;

  static const EdgeInsets _side = EdgeInsets.symmetric(horizontal: AppSpace.s4);

  @override
  Widget build(BuildContext context) {
    final home = controller.home;
    return RefreshIndicator(
      onRefresh: controller.load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s1,
              AppSpace.s4,
              AppSpace.s3,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s3,
                children: [
                  // Nằm trên dải xanh của đầu trang nên dùng chữ sáng.
                  const AppText(
                    'Hôm nay bạn đang thi công ở đâu?',
                    tone: AppTone.onBrandMuted,
                    maxLines: 1,
                  ),
                  HomeCaptureCard(onTap: actions.onCapture),
                  if (home != null)
                    HomeCompanyCard(
                      company: controller.company,
                      profile: home.profile,
                      stats: home.stats,
                      onNewProject: actions.onNewProject,
                      onReport: actions.onReport,
                    ),
                  if (home != null && controller.error.isNotEmpty)
                    AppAlert(controller.error, tone: AppStatusTone.bad),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s3),
                    child: Row(
                      children: [
                        const Expanded(
                          child: AppSectionHeader('Công trình của bạn'),
                        ),
                        if (controller.projects.isNotEmpty)
                          AppLinkButton(
                            label: 'Xem tất cả',
                            onPressed: actions.onOpenProjects,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (home == null || controller.isEmpty)
            SliverToBoxAdapter(child: _state()),
          SliverPadding(
            padding: _side,
            sliver: SliverList.separated(
              itemCount: controller.projects.take(homeProjectLimit).length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
              itemBuilder: (context, index) {
                final p = controller.projects[index];
                return HomeProjectRow(
                  project: p,
                  cover: repo.coverSource(p.cover, p.coverUrl),
                  now: now,
                  onTap: () => actions.onOpenProject(p.id),
                );
              },
            ),
          ),
          if (controller.sites.isNotEmpty) ..._sites(),
          const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.s8)),
        ],
      ),
    );
  }

  Widget _state() {
    if (controller.home == null) {
      return controller.loading
          ? const AppLoading()
          : AppEmptyState.error(controller.error, onRetry: controller.load);
    }
    return const AppEmptyState(
      title: 'Chưa có dự án',
      message: 'Bấm "Đăng dự án" để tạo, rồi chụp nhật ký hằng ngày.',
      icon: AppIcons.stage,
    );
  }

  List<Widget> _sites() => [
    const SliverPadding(
      padding: EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s6,
        AppSpace.s4,
        AppSpace.s3,
      ),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSectionHeader('Công trình Vua Thầu ghi nhận'),
            AppText(
              'CTV Vua Thầu đã chụp, bảng hiệu ghi số điện thoại của bạn.',
              size: AppTextSize.small,
              tone: AppTone.muted,
            ),
          ],
        ),
      ),
    ),
    SliverPadding(
      padding: _side,
      sliver: SliverList.separated(
        itemCount: controller.sites.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
        itemBuilder: (context, index) {
          final site = controller.sites[index];
          final claiming = controller.claiming;
          return HomeSiteRow(
            site: site,
            cover: repo.coverSource(null, site.coverUrl),
            busy: claiming == site.id,
            onClaim: claiming == null ? () => actions.onClaim(site) : null,
            onClosed: () => unawaited(controller.load()),
          );
        },
      ),
    ),
  ];
}
