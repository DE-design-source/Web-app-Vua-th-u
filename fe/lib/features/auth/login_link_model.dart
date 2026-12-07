import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/validators.dart';

/// Link mở app từ trang đăng nhập web: `/app/?as=nhathau|ctv&phone=09...`.
class LoginLinkModel {
  const LoginLinkModel({required this.role, this.phone = ''});

  /// null khi `as` không phải `ctv` hoặc `nhathau`.
  static LoginLinkModel? fromQuery(Map<String, String> query) {
    final role = UserRole.fromApi(query['as'] ?? '');
    if (role == UserRole.other) return null;
    return LoginLinkModel(
      role: role,
      phone: normalizePhone((query['phone'] ?? '').trim()),
    );
  }

  final UserRole role;
  final String phone;

  /// Có SĐT thì đăng nhập luôn.
  bool get autoSubmit => phone.isNotEmpty;
}
