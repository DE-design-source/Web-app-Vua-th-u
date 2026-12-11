import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/site/site_search_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ô tìm địa điểm trên bản đồ CTV (giống app cũ): kết quả của máy chủ, vùng khoanh
/// theo bán kính, đếm công trình và số cần cập nhật trong vùng.
class SiteSearchPanel extends StatelessWidget {
  const SiteSearchPanel({
    super.key,
    required this.controller,
    required this.query,
    required this.onFind,
    required this.onPick,
    required this.onRadius,
  });

  final SiteMapController controller;
  final TextEditingController query;
  final ValueChanged<String> onFind;
  final ValueChanged<SitePlaceModel> onPick;
  final ValueChanged<int> onRadius;

  @override
  Widget build(BuildContext context) {
    final hits = controller.hits ?? const <SitePlaceModel>[];
    final place = controller.place;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        AppMapSearchBar(
          controller: query,
          hint: 'Tìm địa chỉ, công ty, nhà thầu…',
          onSearch: onFind,
        ),
        if (hits.length > 1 && place == null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: AppSize.thumb * 3),
            child: AppCard(
              padded: false,
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final h in hits)
                    AppListTile(
                      leading: h.isSite ? AppIcons.dossier : AppIcons.place,
                      title: h.name,
                      subtitle: h.sub.isEmpty ? null : h.sub,
                      onTap: () => onPick(h),
                    ),
                ],
              ),
            ),
          ),
        if (place != null)
          _PlaceCard(controller: controller, onRadius: onRadius),
      ],
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({required this.controller, required this.onRadius});

  final SiteMapController controller;
  final ValueChanged<int> onRadius;

  static String _radius(int r) => r >= 1000 ? '${r ~/ 1000} km' : '$r m';

  @override
  Widget build(BuildContext context) {
    final place = controller.place;
    if (place == null) return const SizedBox.shrink();
    final (:total, :stale) = controller.countAround();
    final hits = controller.hits?.length ?? 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          Row(
            children: [
              Expanded(child: AppText(place.name, strong: true, maxLines: 2)),
              AppIconButton(
                icon: AppIcons.close,
                label: 'Xoá tìm kiếm',
                onPressed: controller.clearSearch,
              ),
            ],
          ),
          AppText(
            'Trong bán kính ${_radius(controller.radius)}: $total công trình'
            '${stale > 0 ? ' · $stale cần cập nhật' : ''}',
          ),
          Wrap(
            spacing: AppSpace.s2,
            runSpacing: AppSpace.s2,
            children: [
              for (final r in searchRadii)
                AppFilterChip(
                  label: _radius(r),
                  selected: controller.radius == r,
                  onTap: () => onRadius(r),
                ),
            ],
          ),
          if (hits > 1)
            AppLinkButton(
              label: 'Chọn kết quả khác ($hits)',
              onPressed: () => controller.pick(null),
            ),
        ],
      ),
    );
  }
}
