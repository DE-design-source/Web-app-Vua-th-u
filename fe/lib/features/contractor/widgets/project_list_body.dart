import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_projects_controller.dart';
import 'package:buildmap/features/contractor/widgets/project_card.dart';
import 'package:buildmap/features/contractor/widgets/project_company_card.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/features/contractor/widgets/project_sites_section.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:material_ui/material_ui.dart';

/// Nội dung dạng danh sách của màn Dự án: thẻ công ty, bộ lọc, lưới dự án, công trình ghi nhận.
class ProjectListBody extends StatelessWidget {
  const ProjectListBody({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onCreate,
    required this.onShoot,
    required this.onSiteClosed,
    this.onShare,
  });

  final ContractorProjectsController controller;
  final ValueChanged<NtProject> onOpen;
  final VoidCallback onCreate;
  final ValueChanged<NtSite> onShoot;

  /// Trang chi tiết công trình vừa đóng (có thể đã thành dự án).
  final VoidCallback onSiteClosed;

  /// Nút "Chia sẻ" của thẻ công ty; null thì khoá.
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    final projects = controller.projects;
    final sites = controller.sites;
    final filter = controller.filter;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s4,
        AppSpace.s4,
        AppSpace.s12 + AppSpace.s8,
      ),
      children: [
        ProjectCompanyCard(
          company: controller.company,
          regions: controller.regions,
          projects: controller.totalProjects,
          logs: controller.totalLogs,
          verified: controller.home?.profile.verified ?? false,
          onShare: onShare,
        ),
        const SizedBox(height: AppSpace.s4),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (final (status, label) in ntStatusFilters)
              AppFilterChip(
                label: label,
                selected: filter == status,
                onTap: () => controller.select(status),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        if (controller.error.isNotEmpty) ...[
          AppAlert(controller.error, tone: AppStatusTone.bad),
          const SizedBox(height: AppSpace.s4),
        ],
        if (projects.isEmpty && sites.isEmpty)
          filter == null
              ? AppEmptyState(
                  title: 'Chưa có dự án',
                  message: 'Đăng tải dự án đang làm, chụp nhật ký mỗi ngày để có hồ sơ năng lực gửi chủ nhà.',
                  icon: ProjectIcons.building,
                  actionLabel: 'Đăng tải dự án',
                  onAction: onCreate,
                )
              : AppEmptyState(
                  title: 'Không có dự án ${statusLabel(filter).toLowerCase()}',
                  icon: AppIcons.search,
                )
        else
          ProjectGrid(
            projects: projects,
            cover: controller.cover,
            onOpen: onOpen,
          ),
        if (sites.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s6),
          ProjectSitesSection(
            sites: sites,
            cover: controller.siteCover,
            onShoot: onShoot,
            busy: controller.busy,
            onClosed: onSiteClosed,
          ),
        ],
      ],
    );
  }
}
