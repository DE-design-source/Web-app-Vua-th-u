import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/widgets/home_site_row.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// "Công trình Vua Thầu ghi nhận": CTV đã chụp, bảng hiệu ghi SĐT nhà thầu.
class ProjectSitesSection extends StatelessWidget {
  const ProjectSitesSection({
    super.key,
    required this.sites,
    required this.cover,
    required this.onShoot,
    required this.busy,
    this.onClosed,
  });

  final List<NtSite> sites;
  final AppPhotoSource? Function(NtSite site) cover;
  final ValueChanged<NtSite> onShoot;
  final bool busy;

  /// Trang chi tiết công trình vừa đóng: tải lại.
  final VoidCallback? onClosed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionHeader('Công trình Vua Thầu ghi nhận'),
          const AppText(
            'CTV Vua Thầu đã chụp, bảng hiệu ghi số điện thoại của bạn.',
            size: AppTextSize.caption,
            tone: AppTone.muted,
          ),
        ],
      ),
      for (final s in sites)
        _SiteRow(
          site: s,
          cover: cover(s),
          onShoot: busy ? null : () => onShoot(s),
          onOpen: () => openSite(context, s, onClosed: onClosed),
        ),
    ],
  );
}

class _SiteRow extends StatelessWidget {
  const _SiteRow({
    required this.site,
    required this.cover,
    required this.onShoot,
    required this.onOpen,
  });

  final NtSite site;
  final AppPhotoSource? cover;
  final VoidCallback? onShoot;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final at = site.at;
    final address = site.address.isNotEmpty ? site.address : 'Công trình';
    final meta = [
      site.stage,
      site.provinceName,
      if (at != null) 'chụp ${DateFormat('dd/MM').format(toVietnam(at))}',
      '${site.photos} ảnh',
    ].where((x) => x.isNotEmpty).join(' · ');
    return AppCard(
      onTap: onOpen,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox.square(
              dimension: AppSize.thumb,
              child: AppPhoto(source: cover, label: 'Ảnh $address'),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s1,
              children: [
                AppText(address, bold: true, maxLines: 2),
                AppText(
                  meta,
                  size: AppTextSize.caption,
                  tone: AppTone.muted,
                  maxLines: 1,
                ),
                const AppPill('Vua Thầu ghi nhận', tone: AppStatusTone.done),
              ],
            ),
          ),
          AppIconButton(
            icon: AppIcons.camera,
            label: 'Chụp nhật ký $address',
            onPressed: onShoot,
          ),
        ],
      ),
    );
  }
}
