import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/features/auth/widgets/role_card.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 1/2 sau khi nhập SĐT: chọn Cá nhân, Doanh nghiệp hay Cộng tác viên.
/// SĐT chưa có tài khoản thì sang bước điền thông tin; đã có [account] thì
/// vai trò phải khớp tài khoản, chọn xong là vào app.
class RolePage extends StatefulWidget {
  const RolePage({super.key, required this.phone, this.account});

  final String phone;
  final RoleAccount? account;

  @override
  State<RolePage> createState() => _RolePageState();
}

class _RolePageState extends State<RolePage> {
  SignupRole? _role;

  /// Đang mở trang đăng ký: bấm "Tiếp tục" lần nữa thì bỏ qua, không mở hai trang.
  bool _isPushing = false;

  Future<void> _onNext() async {
    final account = widget.account;
    final picked = _role;
    if (account != null && picked != null) return _signIn(account, picked);
    final route = switch (_role) {
      SignupRole.personal => AppRoutes.registerPersonal,
      SignupRole.business => AppRoutes.registerContractor,
      SignupRole.ctv => AppRoutes.register,
      null => null,
    };
    if (route == null || _isPushing) return;
    _isPushing = true;
    try {
      await Navigator.pushNamed(context, route, arguments: widget.phone);
    } finally {
      _isPushing = false;
    }
  }

  Future<void> _signIn(RoleAccount account, SignupRole picked) async {
    if (!account.matches(picked)) {
      showAppSnackBar(
        context,
        account.role == UserRole.nhathau
            ? 'Số này đã có tài khoản Doanh nghiệp. Chọn "Doanh nghiệp" để tiếp tục.'
            : 'Số này đã có tài khoản Cá nhân / Cộng tác viên. Chọn "Cá nhân" '
                  'hoặc "Cộng tác viên" để tiếp tục.',
      );
      return;
    }
    if (_isPushing) return;
    _isPushing = true;
    try {
      // Vào app xong, màn đăng nhập tự đóng cả màn này.
      await account.signIn();
    } finally {
      _isPushing = false;
    }
  }

  @override
  Widget build(BuildContext context) => AppStepFrame(
    step: 1,
    total: 2,
    title: 'Bạn dùng Vua Thầu với vai trò nào?',
    subtitle:
        'Chọn đúng để app hiện đúng tính năng. Bạn có thể đổi lại bất cứ '
        'lúc nào trong Cài đặt.',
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
