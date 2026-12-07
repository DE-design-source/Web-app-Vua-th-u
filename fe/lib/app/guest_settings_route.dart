import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/features/auth/guest_settings_controller.dart';
import 'package:buildmap/features/auth/pages/guest_settings_page.dart';
import 'package:material_ui/material_ui.dart';

/// Trang `/guest-settings`: đăng nhập xong thì đóng; tài khoản nhà thầu thì về hẳn trang gốc.
Widget guestSettingsPage(AppDeps deps) => Builder(
  builder: (context) => GuestSettingsPage(
    controller: GuestSettingsController(
      deps.captureSettings,
      canSaveToDevice: deps.gallery.isSupported,
    ),
    onLogin: () => unawaited(_signIn(context, deps, AppRoutes.login)),
    onRegister: () => unawaited(_signIn(context, deps, AppRoutes.register)),
  ),
);

Future<void> _signIn(BuildContext context, AppDeps deps, String route) async {
  await Navigator.pushNamed(context, route);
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
