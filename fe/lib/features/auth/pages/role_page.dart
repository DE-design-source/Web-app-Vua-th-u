import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/widgets/role_card.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 1/2 tạo tài khoản: SĐT chưa có tài khoản, chọn Cá nhân, Doanh nghiệp, Cộng tác viên
/// hay Thẩm định viên (chỉ đăng nhập, không đăng ký trong app).
class RolePage extends StatefulWidget {
  const RolePage({super.key, required this.phone, this.name = ''});

  final String phone;

  /// Tên ở tài khoản vai trò khác của cùng SĐT.
  final String name;

  @override
  State<RolePage> createState() => _RolePageState();
}

class _RolePageState extends State<RolePage> {
  SignupRole? _role;

  /// Đang mở trang đăng ký: bấm "Tiếp tục" lần nữa thì bỏ qua, không mở hai trang.
  bool _isPushing = false;

  Future<void> _onNext() async {
    final route = switch (_role) {
      SignupRole.personal => AppRoutes.registerPersonal,
      SignupRole.business => AppRoutes.registerContractor,
      SignupRole.ctv => AppRoutes.register,
      // Tài khoản thẩm định do admin tạo: về màn nhập SĐT, đăng nhập với `as: "thamdinh"`.
      SignupRole.appraiser => AppRoutes.login,
      null => null,
    };
    if (route == null || _isPushing) return;
    _isPushing = true;
    try {
      await Navigator.pushNamed(
        context,
        route,
        arguments: _role == SignupRole.appraiser
            ? LoginLinkModel(
                role: UserRole.appraiser,
                phone: widget.phone,
                submit: false,
              )
            : RegisterArgs(widget.phone, name: widget.name),
      );
    } finally {
      _isPushing = false;
    }
  }

  @override
  Widget build(BuildContext context) => AppStepFrame(
    step: 1,
    total: 2,
    title: 'Bạn dùng Vua Thầu với vai trò nào?',
    subtitle: 'Chọn đúng để app hiện đúng tính năng.',
    bottom: AppButton(
      label: 'Tiếp tục',
      onPressed: _role == null ? null : () => unawaited(_onNext()),
    ),
    child: RolePicker(
      selected: _role,
      onPick: (role) => setState(() => _role = role),
    ),
  );
}
