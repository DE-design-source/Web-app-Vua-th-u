import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_switch_tile.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Các nhóm Cài đặt hồ sơ của nhà thầu theo thiết kế: Ảnh & thương hiệu, Tài khoản, Khác.
class AccountSettingsSections extends StatelessWidget {
  const AccountSettingsSections({
    super.key,
    required this.controller,
    required this.onLogo,
    required this.onShare,
    required this.onCameraGrid,
    required this.onSaveToDevice,
    this.onFeedback,
    this.onSupport,
  });

  final ContractorAccountController controller;
  final VoidCallback onLogo;
  final VoidCallback? onShare;
  final ValueChanged<bool> onCameraGrid;
  final ValueChanged<bool> onSaveToDevice;
  final VoidCallback? onFeedback;

  /// "Hỗ trợ, hỏi đáp": mở chat hỗ trợ; null thì ẩn.
  final VoidCallback? onSupport;

  @override
  Widget build(BuildContext context) {
    final hasLogo = controller.home?.profile.hasLogo ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader('Ảnh & thương hiệu', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: Column(
            children: [
              AppListTile(
                leading: AccountIcons.logo,
                leadingTone: AppTone.warning,
                title: 'Logo trên ảnh',
                subtitle: 'Thay bằng logo công ty bạn',
                trailing: _Value(hasLogo ? 'Logo công ty' : 'Tên công ty'),
                onTap: onLogo,
              ),
              const Divider(height: 1),
              const AppListTile(
                leading: AccountIcons.stamp,
                leadingTone: AppTone.warning,
                title: 'Dấu thời gian & vị trí',
                subtitle: 'Ngày giờ, địa chỉ, tọa độ GPS',
                trailing: _Value('Luôn bật'),
              ),
              const Divider(height: 1),
              const AppListTile(
                leading: AppIcons.camera,
                leadingTone: AppTone.info,
                title: 'Chất lượng ảnh',
                trailing: _Value('Cao'),
              ),
              const Divider(height: 1),
              AccountSwitchTile(
                leading: AccountIcons.grid,
                title: 'Lưới căn khung',
                value: controller.cameraGrid,
                onChanged: onCameraGrid,
              ),
              if (!kIsWeb) ...[
                const Divider(height: 1),
                AccountSwitchTile(
                  leading: AccountIcons.download,
                  title: 'Lưu ảnh vào máy',
                  value: controller.saveToDevice,
                  onChanged: onSaveToDevice,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s5),
        const AppSectionHeader('Tài khoản', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: AppListTile(
            leading: AccountIcons.share,
            leadingTone: AppTone.success,
            title: 'Chia sẻ hồ sơ năng lực',
            onTap: onShare,
          ),
        ),
        const SizedBox(height: AppSpace.s5),
        const AppSectionHeader('Khác', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: Column(
            children: [
              const AppListTile(
                leading: AccountIcons.language,
                leadingTone: AppTone.muted,
                title: 'Ngôn ngữ',
                trailing: _Value('Tiếng Việt'),
              ),
              if (onSupport case final support?) ...[
                const Divider(height: 1),
                AppListTile(
                  leading: AppIcons.chat,
                  leadingTone: AppTone.info,
                  title: 'Hỗ trợ, hỏi đáp',
                  subtitle: 'Cách dùng app, câu hỏi thường gặp',
                  onTap: support,
                ),
              ],
              if (onFeedback case final feedback?) ...[
                const Divider(height: 1),
                AppListTile(
                  leading: AccountIcons.help,
                  leadingTone: AppTone.muted,
                  title: 'Hỗ trợ & góp ý',
                  onTap: feedback,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Giá trị hiện tại ở bên phải dòng cài đặt.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      AppText(text, size: AppTextSize.small, tone: AppTone.muted);
}
