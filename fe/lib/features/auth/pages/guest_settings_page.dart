import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/features/auth/widgets/guest_banner.dart';
import 'package:buildmap/features/auth/widgets/guest_settings_sections.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nút User ở màn chụp khi chưa đăng nhập: mời đăng nhập (không bắt buộc) và cài đặt máy ảnh.
class GuestSettingsPage extends StatefulWidget {
  const GuestSettingsPage({
    super.key,
    required this.controller,
    required this.onLogin,
    required this.onRegister,
    required this.onNeedAccount,
  });

  final GuestSettingsController controller;
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  /// Bấm mục cần tài khoản (logo, thông báo, bảo mật, góp ý): mời đăng nhập.
  final VoidCallback onNeedAccount;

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

  Future<void> _onToggle(Future<bool> saving, bool on, String what) async {
    final ok = await saving;
    if (!mounted) return;
    if (ok) {
      showAppSuccess(context, on ? 'Đã bật $what.' : 'Đã tắt $what.');
    } else {
      showAppError(context, 'Không lưu được cài đặt $what. Thử lại.');
    }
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
            GuestBanner(onLogin: widget.onLogin, onRegister: widget.onRegister),
            const SizedBox(height: AppSpace.s5),
            GuestSettingsSections(
              controller: controller,
              onNeedAccount: widget.onNeedAccount,
              onCameraGrid: (on) => unawaited(
                _onToggle(controller.setCameraGrid(on), on, 'lưới căn khung'),
              ),
              onSaveToDevice: (on) => unawaited(
                _onToggle(
                  controller.setSaveToDevice(on),
                  on,
                  'lưu ảnh vào máy',
                ),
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
