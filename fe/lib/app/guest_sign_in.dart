import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/features/auth/widgets/sign_in_required_sheet.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Khách bấm gửi ảnh: mở đăng nhập; true khi đã vào bằng tài khoản CTV.
///
/// Vào bằng tài khoản nhà thầu thì báo, rồi đóng màn chụp của [context] (gốc app đã đổi sang nhà thầu).
Future<bool> guestSignIn(BuildContext context, AppDeps deps) async {
  final session = deps.session;
  if (!session.isGuest) return _isCtv(session);
  final go = await showAppDialog<bool>(
    context,
    builder: (_) => const SignInRequiredSheet(),
  );
  if (go != true || !context.mounted) return false;
  await Navigator.pushNamed(context, AppRoutes.login);
  if (!context.mounted || session.status != SessionStatus.signedIn) {
    return false;
  }
  if (_isCtv(session)) return true;
  // Khách chụp thì ảnh đã lưu vào thư viện ảnh của máy (khi máy hỗ trợ và đang bật).
  final inGallery =
      deps.gallery.isSupported && await deps.captureSettings.readSaveToDevice();
  if (!context.mounted) return false;
  showAppSnackBar(
    context,
    inGallery
        ? 'Bạn đã đăng nhập bằng tài khoản nhà thầu. Ảnh vừa chụp chưa gửi '
              'nhưng đã lưu trong thư viện ảnh của máy.'
        : 'Bạn đã đăng nhập bằng tài khoản nhà thầu. '
              'Ảnh vừa chụp chưa gửi, hãy chụp lại ở màn nhà thầu.',
  );
  final route = ModalRoute.of(context);
  if (route != null && route.isActive) {
    Navigator.of(context).removeRoute(route);
  }
  return false;
}

bool _isCtv(SessionController session) =>
    session.status == SessionStatus.signedIn &&
    !(session.me?.user.isContractor ?? false);
