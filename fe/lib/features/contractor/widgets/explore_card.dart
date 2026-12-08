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
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Một tin thi công: công ty, loại · vai trò · bao lâu trước · khoảng cách, ghi chú, ảnh, Xem hồ sơ / Liên hệ.
class ExploreCard extends StatelessWidget {
  const ExploreCard({
    super.key,
    required this.item,
    required this.photoUrl,
    required this.now,
    required this.onPortfolio,
    required this.onContact,
  });

  final NtExploreItem item;

  /// Link ảnh đầu tiên; rỗng khi tin không có ảnh.
  final String photoUrl;
  final DateTime now;
  final VoidCallback onPortfolio;
  final VoidCallback onContact;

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
    const inset = EdgeInsets.symmetric(horizontal: AppSpace.s3);
    return AppCard(
      padded: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Row(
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
                              bold: true,
                              maxLines: 1,
                            ),
                          ),
                          if (item.verified)
                            Icon(
                              AccountIcons.verified,
                              size: AppFont.md,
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
                if (item.mine)
                  const AppPill('Của bạn', tone: AppStatusTone.warn),
              ],
            ),
          ),
          Padding(
            padding: inset,
            child: AppText(item.project, strong: true, maxLines: 1),
          ),
          if (item.address.isNotEmpty)
            Padding(
              padding: inset,
              child: AppText(
                item.address,
                size: AppTextSize.small,
                tone: AppTone.muted,
                maxLines: 1,
              ),
            ),
          if (item.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s3,
                AppSpace.s1,
                AppSpace.s3,
                0,
              ),
              child: AppText(item.note, maxLines: 3),
            ),
          const SizedBox(height: AppSpace.s3),
          ExplorePhotos(
            url: photoUrl,
            total: item.photoCount,
            hasGps: item.lat != null && item.lng != null,
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s2),
            child: Row(
              spacing: AppSpace.s2,
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Xem hồ sơ',
                    variant: AppButtonVariant.ghost,
                    onPressed: item.portfolio.isEmpty ? null : onPortfolio,
                  ),
                ),
                Expanded(
                  child: canContact
                      ? AppButton(
                          label: 'Liên hệ',
                          icon: AccountIcons.call,
                          variant: AppButtonVariant.accent,
                          onPressed: onContact,
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
