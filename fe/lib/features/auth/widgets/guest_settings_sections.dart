import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Icon riêng của Cài đặt khách (chưa có trong AppIcons).
abstract final class _Icons {
  static const IconData branding = Icons.branding_watermark_outlined;
  static const IconData quality = Icons.hd_outlined;
  static const IconData notifications = Icons.notifications_none_rounded;
  static const IconData language = Icons.translate_rounded;
  static const IconData support = Icons.support_agent_rounded;
}

/// Các mục Cài đặt của khách theo thiết kế: Ảnh & thương hiệu, Tài khoản, Khác.
/// Việc cần tài khoản (logo, thông báo, bảo mật, góp ý) gọi [onNeedAccount].
class GuestSettingsSections extends StatelessWidget {
  const GuestSettingsSections({
    super.key,
    required this.controller,
    required this.onNeedAccount,
  });

  final GuestSettingsController controller;
  final VoidCallback onNeedAccount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const AppSectionHeader('ẢNH & THƯƠNG HIỆU', small: true),
      const SizedBox(height: AppSpace.s2),
      AppCard(
        child: Column(
          children: [
            AppListTile(
              leading: _Icons.branding,
              title: 'Logo trên ảnh',
              subtitle: 'Thay bằng logo của bạn',
              trailing: const _Value('Vua Thầu'),
              onTap: onNeedAccount,
            ),
            const AppListTile(
              leading: AppIcons.place,
              title: 'Dấu thời gian & vị trí',
              subtitle: 'Ngày giờ, địa chỉ, tọa độ GPS',
              trailing: _Value('Luôn bật'),
            ),
            const AppListTile(
              leading: _Icons.quality,
              title: 'Chất lượng ảnh',
              trailing: _Value('Cao'),
            ),
            _SwitchTile(
              leading: AppIcons.grid,
              title: 'Lưới căn khung',
              value: controller.cameraGrid,
              onChanged: controller.setCameraGrid,
            ),
            if (controller.canSaveToDevice)
              _SwitchTile(
                leading: AppIcons.download,
                title: 'Lưu ảnh vào máy',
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
              leading: _Icons.notifications,
              title: 'Thông báo',
              onTap: onNeedAccount,
            ),
            AppListTile(
              leading: AppIcons.lock,
              title: 'Bảo mật tài khoản',
              onTap: onNeedAccount,
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s5),
      const AppSectionHeader('KHÁC', small: true),
      const SizedBox(height: AppSpace.s2),
      AppCard(
        child: Column(
          children: [
            const AppListTile(
              leading: _Icons.language,
              title: 'Ngôn ngữ',
              trailing: _Value('Tiếng Việt'),
            ),
            AppListTile(
              leading: _Icons.support,
              title: 'Hỗ trợ & góp ý',
              onTap: onNeedAccount,
            ),
          ],
        ),
      ),
    ],
  );
}

/// Giá trị hiện tại ở bên phải dòng cài đặt.
class _Value extends StatelessWidget {
  const _Value(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      AppText(text, size: AppTextSize.small, tone: AppTone.muted);
}

/// Dòng bật / tắt: icon, tiêu đề, công tắc bên phải.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.leading,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData leading;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return MergeSemantics(
      child: AppListTile(
        title: title,
        leading: leading,
        onTap: () => onChanged(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: c.success,
          activeThumbColor: c.onPrimary,
          inactiveTrackColor: c.surfaceAlt,
          inactiveThumbColor: c.field,
          trackOutlineColor: WidgetStatePropertyAll(c.borderStrong),
        ),
      ),
    );
  }
}
