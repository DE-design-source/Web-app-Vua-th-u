import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/explore_feed.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

/// Tin mới của Khám phá: ô tìm trên dải xanh, chip lọc, "Xem bản đồ" và danh sách tin.
class ExplorePanel extends StatelessWidget {
  const ExplorePanel({
    super.key,
    required this.controller,
    required this.query,
    required this.repo,
    required this.onOpen,
    this.showMapLink = true,
  });

  final ContractorExploreController controller;
  final TextEditingController query;
  final ContractorRepository repo;
  final ExploreOpen onOpen;

  /// "Xem bản đồ" dự án của tôi; khách không có.
  final bool showMapLink;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: AppMapSearchBar(
          controller: query,
          hint: 'Tìm thợ hồ, điện nước, sơn…',
          onSearch: controller.submit,
        ),
      ),
      SizedBox(
        height: AppSize.control + AppSpace.s2,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s2,
            AppSpace.s4,
            0,
          ),
          children: [
            for (final (value, label) in ntExploreFilters)
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.s2),
                child: Center(
                  child: AppFilterChip(
                    label: label,
                    selected: controller.filter == value,
                    onTap: () => controller.setFilter(value),
                  ),
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: Row(
          children: [
            const Expanded(child: AppSectionHeader('Đang hoạt động gần bạn')),
            if (showMapLink)
              AppLinkButton(
                label: 'Xem bản đồ',
                onPressed: () => controller.setMap(true),
              ),
          ],
        ),
      ),
      Expanded(
        child: ExploreFeed(controller: controller, repo: repo, onOpen: onOpen),
      ),
    ],
  );
}
