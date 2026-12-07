import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_initials.dart';
import 'package:buildmap/features/contractor/widgets/explore_photos.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Một tin thi công: công ty, bao lâu trước, khoảng cách, dự án, ảnh, Xem hồ sơ / Gọi / Zalo.
class ExploreCard extends StatelessWidget {
  const ExploreCard({
    super.key,
    required this.item,
    required this.photoUrls,
    required this.now,
    required this.onPortfolio,
    required this.onCall,
    required this.onZalo,
  });

  final NtExploreItem item;
  final List<String> photoUrls;
  final DateTime now;
  final VoidCallback onPortfolio;
  final VoidCallback onCall;
  final VoidCallback onZalo;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final km = item.distanceKm;
    final tags = [item.kind, item.role].where((s) => s.isNotEmpty).join(' · ');
    final meta = [
      if (tags.isNotEmpty) tags,
      timeAgo(item.takenAt, now),
      if (km != null) formatDistance(km * 1000),
    ].join(' · ');
    final canContact = item.phone.isNotEmpty && !item.mine;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            spacing: AppSpace.s3,
            children: [
              AccountInitials(initials(item.company)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: AppSpace.s1,
                      children: [
                        Flexible(
                          child: AppText(
                            item.company,
                            strong: true,
                            maxLines: 1,
                          ),
                        ),
                        if (item.verified)
                          Icon(
                            AccountIcons.verified,
                            size: AppFont.lg,
                            color: c.primary,
                            semanticLabel: 'Đã xác minh',
                          ),
                      ],
                    ),
                    AppText(
                      meta,
                      size: AppTextSize.caption,
                      tone: AppTone.muted,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              if (item.mine) const AppPill('Của bạn', tone: AppStatusTone.warn),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s1,
            children: [
              AppText(item.project, strong: true),
              if (item.address.isNotEmpty)
                Row(
                  spacing: AppSpace.s1,
                  children: [
                    Icon(AppIcons.place, size: AppFont.md, color: c.textMuted),
                    Expanded(
                      child: AppText(
                        item.address,
                        size: AppTextSize.small,
                        tone: AppTone.muted,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              if (item.note.isNotEmpty) AppText(item.note, maxLines: 3),
            ],
          ),
          ExplorePhotos(urls: photoUrls, total: item.photoCount),
          Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(
                child: AppButton(
                  label: 'Xem hồ sơ',
                  icon: AccountIcons.portfolio,
                  variant: AppButtonVariant.brand,
                  onPressed: item.portfolio.isEmpty ? null : onPortfolio,
                ),
              ),
              if (canContact) ...[
                AppIconButton(
                  icon: AccountIcons.call,
                  label: 'Gọi ${item.company}',
                  color: c.primary,
                  onPressed: onCall,
                ),
                AppIconButton(
                  icon: AccountIcons.chat,
                  label: 'Nhắn Zalo ${item.company}',
                  color: c.primary,
                  onPressed: onZalo,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
