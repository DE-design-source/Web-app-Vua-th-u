import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:material_ui/material_ui.dart';

/// Hàng chip lọc nhóm ghim, cuộn ngang.
class SiteFilterBar extends StatelessWidget {
  const SiteFilterBar({
    super.key,
    required this.controller,
    required this.dupDays,
  });

  final SiteMapController controller;
  final int dupDays;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final chips = [
      (SiteFilter.all, 'Tất cả', null),
      if (!controller.guest) (SiteFilter.mine, 'Của bạn', c.pinMine),
      (SiteFilter.recent, 'Chưa quá $dupDays ngày', c.pinRecent),
      (SiteFilter.stale, 'Quá $dupDays ngày', c.pinStale),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
      child: Row(
        spacing: AppSpace.s2,
        children: [
          for (final (filter, label, dot) in chips)
            AppFilterChip(
              label: label,
              count: controller.count(filter),
              dot: dot,
              selected: controller.filter == filter,
              onTap: () => controller.select(filter),
            ),
        ],
      ),
    );
  }
}
