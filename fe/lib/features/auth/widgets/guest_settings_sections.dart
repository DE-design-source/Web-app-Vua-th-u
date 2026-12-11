import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Icon riêng của Cài đặt khách (chưa có trong AppIcons).
abstract final class _Icons {
  static const IconData branding = Icons.image_outlined;
  static const IconData grid = Icons.tag;
  static const IconData stamp = Icons.subtitles_outlined;
  static const IconData notifications = Icons.notifications_none_rounded;
  static const IconData language = Icons.language;
  static const IconData support = Icons.help_outline;
}

/// Mục chưa làm (giống app cũ).
const String _soon = 'Sắp có';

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
              leadingTone: AppTone.warning,
              title: 'Logo trên ảnh',
              subtitle: 'Thay bằng logo của bạn',
              trailing: const _Value('Vua Thầu'),
              onTap: onNeedAccount,
            ),
            const Divider(height: 1),
            AppListTile(
              leading: _Icons.stamp,
              leadingTone: AppTone.warning,
              title: 'Dấu thời gian & vị trí',
              subtitle: 'Ngày giờ, địa chỉ, tọa độ GPS',
              trailing: const _Value('Luôn bật'),
              onTap: () => showAppSnackBar(
                context,
                'Ảnh chụp bằng camera Vua Thầu luôn in ngày giờ, địa chỉ '
                'và toạ độ GPS.',
              ),
            ),
            const Divider(height: 1),
            AppListTile(
              leading: AppIcons.camera,
              leadingTone: AppTone.info,
              title: 'Chất lượng ảnh',
              trailing: const _Value('Cao'),
              onTap: () => showAppSnackBar(context, _soon),
            ),
            const Divider(height: 1),
            _SwitchTile(
              leading: _Icons.grid,
              title: 'Lưới căn khung',
              value: controller.cameraGrid,
              onChanged: controller.setCameraGrid,
            ),
            if (controller.canSaveToDevice) ...[
              const Divider(height: 1),
              _SwitchTile(
                leading: Icons.file_download_outlined,
                title: 'Lưu ảnh vào máy',
                value: controller.saveToDevice,
                onChanged: controller.setSaveToDevice,
              ),
            ],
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
              leadingTone: AppTone.success,
              title: 'Thông báo',
              onTap: onNeedAccount,
            ),
            const Divider(height: 1),
            AppListTile(
              leading: AppIcons.lock,
              leadingTone: AppTone.success,
              title: 'Bảo mật & mật khẩu',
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
            AppListTile(
              leading: _Icons.language,
              leadingTone: AppTone.muted,
              title: 'Ngôn ngữ',
              trailing: const _Value('Tiếng Việt'),
              onTap: () => showAppSnackBar(context, _soon),
            ),
            const Divider(height: 1),
            AppListTile(
              leading: _Icons.support,
              leadingTone: AppTone.muted,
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
        leadingTone: AppTone.info,
        onTap: () => onChanged(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: c.success,
          activeThumbColor: c.onPrimary,
          inactiveTrackColor: c.borderStrong,
          inactiveThumbColor: c.surface,
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        ),
      ),
    );
  }
}
