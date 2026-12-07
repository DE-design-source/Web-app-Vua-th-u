import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/explore_feed.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:material_ui/material_ui.dart';

/// "Tin mới" của Khám phá: ô tìm, chip lọc và danh sách tin.
class ExplorePanel extends StatelessWidget {
  const ExplorePanel({
    super.key,
    required this.controller,
    required this.query,
    required this.repo,
    required this.onOpen,
  });

  final ContractorExploreController controller;
  final TextEditingController query;
  final ContractorRepository repo;
  final ExploreOpen onOpen;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s3,
          AppSpace.s4,
          0,
        ),
        child: AppTextField(
          label: 'Tìm kiếm',
          controller: query,
          placeholder: 'Tìm nhà thầu, dự án, khu vực…',
          onChanged: controller.search,
          onSubmitted: controller.submit,
        ),
      ),
      SizedBox(
        height: AppSize.control,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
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
      Expanded(
        child: ExploreFeed(controller: controller, repo: repo, onOpen: onOpen),
      ),
    ],
  );
}

/// Chuyển "Tin mới" / "Bản đồ" ở đầu Khám phá.
class ExploreModeBar extends StatelessWidget {
  const ExploreModeBar({
    super.key,
    required this.showMap,
    required this.onChanged,
  });

  final bool showMap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.s4,
      AppSpace.s3,
      AppSpace.s4,
      0,
    ),
    child: Row(
      children: [
        AppFilterChip(
          label: 'Tin mới',
          selected: !showMap,
          onTap: () => onChanged(false),
        ),
        const SizedBox(width: AppSpace.s2),
        AppFilterChip(
          label: 'Bản đồ',
          selected: showMap,
          onTap: () => onChanged(true),
        ),
      ],
    ),
  );
}
