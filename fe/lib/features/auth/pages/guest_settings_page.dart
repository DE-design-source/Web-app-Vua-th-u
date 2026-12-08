import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nút User ở màn chụp khi chưa đăng nhập: mời đăng nhập (không bắt buộc) và cài đặt máy ảnh.
class GuestSettingsPage extends StatefulWidget {
  const GuestSettingsPage({
    super.key,
    required this.controller,
    required this.onLogin,
    required this.onRegister,
  });

  final GuestSettingsController controller;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  State<GuestSettingsPage> createState() => _GuestSettingsPageState();
}

class _GuestSettingsPageState extends State<GuestSettingsPage> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.load());
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Cài đặt hồ sơ',
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        if (controller.isLoading) return const AppLoading();
        return ListView(
          padding: const EdgeInsets.all(AppSpace.s4),
          children: [
            _GuestBanner(
              onLogin: widget.onLogin,
              onRegister: widget.onRegister,
            ),
            const SizedBox(height: AppSpace.s5),
            const AppSectionHeader('ẢNH & THƯƠNG HIỆU', small: true),
            const SizedBox(height: AppSpace.s2),
            AppCard(
              child: Column(
                children: [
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
            const SizedBox(height: AppSpace.s4),
            const AppText(
              'Vua Thầu Map · phiên bản ${Env.appVersion}',
              size: AppTextSize.caption,
              tone: AppTone.subtle,
              align: TextAlign.center,
            ),
          ],
        );
      },
    ),
  );
}

class _GuestBanner extends StatelessWidget {
  const _GuestBanner({required this.onLogin, required this.onRegister});

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) => AppCard(
    selected: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s4,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s3,
          children: [
            AppIconBox(AppIcons.camera, warm: true),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  AppText('Bạn chưa đăng nhập', bold: true),
                  AppText(
                    'Đăng nhập để nhận được các tính năng vượt trội '
                    'từ Vua Thầu Map',
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          spacing: AppSpace.s3,
          children: [
            Expanded(
              child: AppButton(
                label: 'Đăng nhập',
                variant: AppButtonVariant.brand,
                onPressed: onLogin,
              ),
            ),
            Expanded(
              child: AppButton(
                label: 'Đăng ký',
                variant: AppButtonVariant.secondary,
                onPressed: onRegister,
              ),
            ),
          ],
        ),
      ],
    ),
  );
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
