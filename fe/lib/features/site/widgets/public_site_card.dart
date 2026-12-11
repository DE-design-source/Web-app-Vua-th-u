import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/site/public_site_list_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_home_cover_card.dart';
import 'package:buildmap/shared/ui/app_map_pin.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ công trình ở Trang chủ của khách: ảnh 4:3, lần chụp, giai đoạn, ghim màu, địa chỉ, nhà thầu.
class PublicSiteCard extends StatelessWidget {
  const PublicSiteCard({
    super.key,
    required this.site,
    required this.coverUrl,
    required this.staleDays,
    required this.now,
    required this.onTap,
  });

  final PublicSitePointModel site;

  /// Link đầy đủ của ảnh bìa; rỗng khi chưa có ảnh.
  final String coverUrl;
  final int staleDays;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final at = site.lastAt;
    final stale = at == null || now.difference(at) > Duration(days: staleDays);
    return Semantics(
      label: 'Xem công trình ${site.street}',
      button: true,
      child: AppCoverCard(
        aspectRatio: 4 / 3,
        cover: AppPhoto(
          source: coverUrl.isEmpty ? null : AppPhotoSource(coverUrl, const {}),
          label: 'Ảnh công trình ${site.street}',
        ),
        onTap: onTap,
        topLeft: at == null
            ? null
            : AppPill(
                formatDaysAgo(at, now),
                tone: AppStatusTone.done,
                solid: true,
              ),
        topRight: AppMapPin(
          color: stale ? c.pinStale : c.pinRecent,
          small: true,
        ),
        bottomRight: site.stage.isEmpty
            ? null
            : AppPill(site.stage, onPhoto: true),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s1,
          children: [
            AppText(site.street, bold: true, maxLines: 1),
            if (site.area.isNotEmpty)
              AppText(
                site.area,
                size: AppTextSize.small,
                tone: AppTone.muted,
                maxLines: 1,
              ),
            if (site.contractor.isNotEmpty)
              AppText(site.contractor, size: AppTextSize.small, maxLines: 1),
          ],
        ),
      ),
    );
  }
}
