import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/widgets/role_card.dart';
import 'package:buildmap/shared/layout/app_step_frame.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:material_ui/material_ui.dart';

/// Bước 1/2 tạo tài khoản: SĐT chưa có tài khoản, chọn Doanh nghiệp hay Cộng tác viên.
class RolePage extends StatefulWidget {
  const RolePage({super.key, required this.phone});

  final String phone;

  @override
  State<RolePage> createState() => _RolePageState();
}

class _RolePageState extends State<RolePage> {
  UserRole? _role;

  void _onNext() {
    final route = switch (_role) {
      UserRole.nhathau => AppRoutes.registerContractor,
      UserRole.ctv => AppRoutes.register,
      _ => null,
    };
    if (route == null) return;
    unawaited(Navigator.pushNamed(context, route, arguments: widget.phone));
  }

  @override
  Widget build(BuildContext context) => AppStepFrame(
    step: 1,
    total: 2,
    title: 'Bạn dùng Vua Thầu với vai trò nào?',
    subtitle: 'Chọn đúng để app hiện đúng tính năng cho bạn.',
    bottom: AppButton(
      label: 'Tiếp tục',
      onPressed: _role == null ? null : _onNext,
    ),
    child: RolePicker(
      selected: _role,
      onPick: (role) => setState(() => _role = role),
    ),
  );
}
