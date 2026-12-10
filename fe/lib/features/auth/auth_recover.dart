import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_repository.dart';

/// Gửi đăng ký lỗi mạng / hết giờ / 409 nhưng máy chủ có thể đã tạo tài khoản:
/// thử vào bằng SĐT. true khi đã vào phiên.
bool shouldRecoverSignIn(ApiException e) =>
    e.status == 409 || e.code == 'timeout' || e.code == 'network';

Future<bool> recoverSignIn(
  AuthRepository repository,
  SessionController session,
  String phone,
  UserRole as,
) async {
  try {
    final result = await repository.phone(phone, as: as);
    final auth = result.session;
    if (auth == null) return false;
    await session.signIn(auth.accessToken, result.phone);
    return true;
  } on Exception {
    // Lỗi mạng hoặc kho bảo mật trên máy: không vào được, nơi gọi báo lỗi gốc.
    return false;
  }
}
