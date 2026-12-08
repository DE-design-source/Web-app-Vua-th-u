import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/features/auth/pages/guest_settings_page.dart';
import 'package:buildmap/features/auth/widgets/sign_in_required_sheet.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Trang `/guest-settings`: đăng nhập xong thì đóng; tài khoản nhà thầu thì về hẳn trang gốc.
Widget guestSettingsPage(AppDeps deps) => Builder(
  builder: (context) => GuestSettingsPage(
    controller: GuestSettingsController(
      deps.captureSettings,
      canSaveToDevice: deps.gallery.isSupported,
    ),
    onLogin: () => unawaited(_signIn(context, deps)),
    // Màn đăng nhập cũng là màn tạo tài khoản: SĐT chưa có thì chọn vai trò (CTV / nhà thầu).
    onRegister: () => unawaited(_signIn(context, deps)),
    onNeedAccount: () => unawaited(_askSignIn(context, deps)),
  ),
);

Future<void> _askSignIn(BuildContext context, AppDeps deps) async {
  final go = await showAppDialog<bool>(
    context,
    builder: (_) => const SignInRequiredSheet(),
  );
  if (go == true && context.mounted) await _signIn(context, deps);
}

Future<void> _signIn(BuildContext context, AppDeps deps) async {
  await Navigator.pushNamed(context, AppRoutes.login);
  if (!context.mounted || deps.session.status != SessionStatus.signedIn) {
    return;
  }
  final navigator = Navigator.of(context);
  if (deps.session.me?.user.isContractor ?? false) {
    navigator.popUntil((r) => r.isFirst);
  } else {
    navigator.pop();
  }
}
