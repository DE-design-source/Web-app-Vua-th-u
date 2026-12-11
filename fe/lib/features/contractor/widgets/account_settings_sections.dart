import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_account_controller.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/features/contractor/widgets/account_switch_tile.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_role_switch_tile.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Các nhóm Cài đặt hồ sơ của nhà thầu theo thiết kế: Ảnh & thương hiệu, Tài khoản, Khác.
class AccountSettingsSections extends StatelessWidget {
  const AccountSettingsSections({
    super.key,
    required this.controller,
    required this.session,
    required this.onLogo,
    required this.onShare,
    this.onFeedback,
  });

  final ContractorAccountController controller;
  final SessionController session;
  final VoidCallback onLogo;
  final VoidCallback? onShare;
  final VoidCallback? onFeedback;

  static void _soon(BuildContext context) => showAppSnackBar(context, 'Sắp có');

  @override
  Widget build(BuildContext context) {
    final hasLogo = controller.home?.profile.hasLogo ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader('ẢNH & THƯƠNG HIỆU', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: Column(
            children: [
              AppListTile(
                leading: AccountIcons.logo,
                leadingTone: AppTone.warning,
                title: 'Logo trên ảnh',
                subtitle: 'Thay bằng logo công ty bạn',
                trailing: hasLogo ? const _Value('Logo công ty') : null,
                onTap: onLogo,
              ),
              const Divider(height: 1),
              AppListTile(
                leading: AccountIcons.stamp,
                leadingTone: AppTone.warning,
                title: 'Dấu thời gian & vị trí',
                subtitle: 'Ngày giờ, địa chỉ, tọa độ GPS',
                onTap: () => _soon(context),
              ),
              const Divider(height: 1),
              AppListTile(
                leading: AppIcons.camera,
                leadingTone: AppTone.info,
                title: 'Chất lượng ảnh',
                onTap: () => _soon(context),
              ),
              const Divider(height: 1),
              AccountSwitchTile(
                leading: AccountIcons.grid,
                title: 'Lưới căn khung',
                value: controller.cameraGrid,
                onChanged: controller.setCameraGrid,
              ),
              const Divider(height: 1),
              AccountSwitchTile(
                leading: AccountIcons.download,
                title: 'Lưu ảnh vào máy',
                subtitle: kIsWeb
                    ? 'Tải ảnh nhật ký xuống máy khi tải lên'
                    : 'Lưu vào thư viện ảnh (album Vua Thầu)',
                value: controller.saveToDevice,
                onChanged: controller.setSaveToDevice,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s5),
        const AppSectionHeader('TÀI KHOẢN', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: Column(
            children: [
              AppListTile(
                leading: AccountIcons.payment,
                leadingTone: AppTone.success,
                title: 'Thanh toán & tài khoản ngân hàng',
                onTap: () => _soon(context),
              ),
              const Divider(height: 1),
              AppListTile(
                leading: AccountIcons.notifications,
                leadingTone: AppTone.success,
                title: 'Thông báo',
                onTap: () => _soon(context),
              ),
              const Divider(height: 1),
              AppListTile(
                leading: AccountIcons.security,
                leadingTone: AppTone.success,
                title: 'Bảo mật & mật khẩu',
                onTap: () => _soon(context),
              ),
              const Divider(height: 1),
              AppRoleSwitchTile(session: session),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s5),
        const AppSectionHeader('KHÁC', small: true),
        const SizedBox(height: AppSpace.s2),
        AppCard(
          child: Column(
            children: [
              AppListTile(
                leading: AccountIcons.share,
                leadingTone: AppTone.muted,
                title: 'Chia sẻ hồ sơ năng lực',
                subtitle: 'Gửi link các dự án của bạn cho khách',
                onTap: onShare,
              ),
              const Divider(height: 1),
              AppListTile(
                leading: AccountIcons.language,
                leadingTone: AppTone.muted,
                title: 'Ngôn ngữ',
                trailing: const _Value('Tiếng Việt'),
                onTap: () => _soon(context),
              ),
              if (onFeedback case final feedback?) ...[
                const Divider(height: 1),
                AppListTile(
                  leading: AccountIcons.help,
                  leadingTone: AppTone.muted,
                  title: 'Hỗ trợ & góp ý',
                  subtitle: 'Chấm điểm app, gửi góp ý cho Vua Thầu',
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
