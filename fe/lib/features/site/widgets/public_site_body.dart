import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/site/public_site_model.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nội dung chi tiết công trình công khai: ảnh, thông tin, Google Maps, mời đăng nhập.
class PublicSiteBody extends StatelessWidget {
  const PublicSiteBody({
    super.key,
    required this.site,
    required this.photoUrl,
    required this.now,
    required this.onPhoto,
    this.onMaps,
    this.onLogin,
  });

  final PublicSiteDetailModel site;
  final String Function(String path) photoUrl;
  final DateTime now;
  final ValueChanged<int> onPhoto;

  /// Mở Google Maps; null khi công trình không có toạ độ.
  final VoidCallback? onMaps;

  /// Khách: mời đăng nhập; null khi đã đăng nhập.
  final VoidCallback? onLogin;

  @override
  Widget build(BuildContext context) {
    final taken = site.takenAt;
    final meta = [
      site.provinceName,
      site.stage,
      if (taken != null) 'chụp ${formatDaysAgo(taken, now).toLowerCase()}',
    ].where((s) => s.isNotEmpty).join(' · ');
    final floors = site.floors;
    final login = onLogin;
    final maps = onMaps;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        AppText(
          site.address.isEmpty ? 'Công trình' : site.address,
          size: AppTextSize.large,
          bold: true,
        ),
        const SizedBox(height: AppSpace.s1),
        AppText(meta, tone: AppTone.muted),
        const SizedBox(height: AppSpace.s4),
        if (site.photos.isEmpty)
          const AppText('Chưa có ảnh.', tone: AppTone.muted)
        else
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpace.s2,
            crossAxisSpacing: AppSpace.s2,
            children: [
              for (var i = 0; i < site.photos.length; i++)
                AppPhotoTile(
                  photo: AppPhoto(
                    source: AppPhotoSource(
                      photoUrl(site.photos[i].path),
                      const {},
                    ),
                    label: 'Ảnh ${i + 1}',
                  ),
                  onTap: () => onPhoto(i),
                ),
            ],
          ),
        const SizedBox(height: AppSpace.s5),
        const AppSectionHeader('Thông tin công trình'),
        AppCard(
          padded: false,
          child: Column(
            children: [
              AppListTile(title: 'Địa chỉ', subtitle: _or(site.address)),
              AppListTile(
                title: 'Tỉnh, thành',
                subtitle: _or(site.provinceName),
              ),
              AppListTile(title: 'Giai đoạn', subtitle: _or(site.stage)),
              AppListTile(
                title: 'Số tầng',
                subtitle: floors == null ? '-' : '$floors',
              ),
              AppListTile(
                title: 'Nhà thầu',
                subtitle: _or(displayCompanyName(site.contractor)),
              ),
            ],
          ),
        ),
        if (maps != null) ...[
          const SizedBox(height: AppSpace.s4),
          AppButton(
            label: 'Xem trên Google Maps',
            variant: AppButtonVariant.secondary,
            onPressed: maps,
          ),
        ],
        if (login != null) ...[
          const SizedBox(height: AppSpace.s4),
          AppCard(
            selected: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s3,
              children: [
                const AppText(
                  'Xem SĐT nhà thầu, chụp công trình nhận tiền: '
                  'đăng nhập bằng số điện thoại.',
                ),
                AppButton(label: 'Đăng nhập / Đăng ký CTV', onPressed: login),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static String _or(String value) => value.isEmpty ? '-' : value;
}
