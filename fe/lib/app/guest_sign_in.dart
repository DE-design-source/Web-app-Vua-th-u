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
  await closeCaptureForContractor(context, deps);
  return false;
}

/// Khách vừa vào bằng tài khoản nhà thầu: báo ảnh chưa gửi (nếu có), đóng màn chụp của [context].
Future<void> closeCaptureForContractor(
  BuildContext context,
  AppDeps deps, {
  bool hasMedia = true,
}) async {
  // Khách chụp thì ảnh đã lưu vào thư viện ảnh của máy (khi máy hỗ trợ và đang bật).
  final inGallery =
      deps.gallery.isSupported && await deps.captureSettings.readSaveToDevice();
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    !hasMedia
        ? 'Bạn đã đăng nhập bằng tài khoản nhà thầu.'
        : inGallery
        ? 'Bạn đã đăng nhập bằng tài khoản nhà thầu. Ảnh vừa chụp chưa gửi '
              'nhưng đã lưu trong thư viện ảnh của máy.'
        : 'Bạn đã đăng nhập bằng tài khoản nhà thầu. '
              'Ảnh vừa chụp chưa gửi, hãy chụp lại ở màn nhà thầu.',
  );
  final route = ModalRoute.of(context);
  if (route != null && route.isActive) {
    Navigator.of(context).removeRoute(route);
  }
}

/// Nhà thầu bấm Tải lên sau khi hết phiên: mời đăng nhập lại; true khi vào đúng tài khoản [ownerId]
/// đã chụp. Sai tài khoản thì báo, ảnh vẫn giữ ở màn chụp.
Future<bool> contractorSignIn(
  BuildContext context,
  AppDeps deps,
  int? ownerId,
) async {
  final session = deps.session;
  if (session.isGuest) {
    final go = await showAppDialog<bool>(
      context,
      builder: (_) => const SignInRequiredSheet(),
    );
    if (go != true || !context.mounted) return false;
    await Navigator.pushNamed(context, AppRoutes.login);
    if (!context.mounted || session.isGuest) return false;
  }
  final user = session.me?.user;
  if (user != null && user.isContractor && user.id == ownerId) return true;
  showAppError(
    context,
    'Ảnh này chụp bằng tài khoản nhà thầu khác. Đăng nhập lại đúng tài khoản đó để tải lên.',
  );
  return false;
}

bool _isCtv(SessionController session) =>
    session.status == SessionStatus.signedIn &&
    !(session.me?.user.isContractor ?? false);

/// Trang hồ sơ, trang ngân hàng giữ lại khi hết phiên: trước khi gửi thì mời đăng nhập lại;
/// true khi đã vào lại đúng tài khoản [ownerId] mở trang. Sai tài khoản thì báo, chữ đã gõ vẫn giữ.
Future<bool> signInAgain(
  BuildContext context,
  AppDeps deps,
  int? ownerId,
) async {
  final session = deps.session;
  if (session.isGuest) {
    final go = await showAppDialog<bool>(
      context,
      builder: (_) => const SignInRequiredSheet(),
    );
    if (go != true || !context.mounted) return false;
    await Navigator.pushNamed(context, AppRoutes.login);
    if (!context.mounted || session.isGuest) return false;
  }
  if (session.me?.user.id == ownerId) return true;
  showAppError(
    context,
    'Trang này mở bằng tài khoản khác. Đăng nhập lại đúng tài khoản đó để gửi tiếp.',
  );
  return false;
}
