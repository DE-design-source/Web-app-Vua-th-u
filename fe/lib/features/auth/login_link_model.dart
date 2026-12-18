import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/utils/validators.dart';

/// Link mở app từ trang đăng nhập web: `/app/?as=nhathau|ctv|thamdinh`, SĐT gửi qua sessionStorage (link cũ: `&phone=09...`).
class LoginLinkModel {
  const LoginLinkModel({
    required this.role,
    this.phone = '',
    this.submit = true,
  });

  /// null khi `as` không phải `ctv`, `nhathau` hoặc `thamdinh`.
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

  /// false: chỉ điền sẵn SĐT và vai trò, chờ bấm "Tiếp tục" (chọn Thẩm định viên ở bước chọn vai trò).
  final bool submit;

  /// Có SĐT thì đăng nhập luôn.
  bool get autoSubmit => submit && phone.isNotEmpty;
}
