import 'package:buildmap/core/network/api_exception.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Dòng "Chuyển sang vai trò ..." ở nhóm Tài khoản: đổi CTV <-> Doanh nghiệp trên cùng SĐT, không đăng xuất.
class AppRoleSwitchTile extends StatefulWidget {
  const AppRoleSwitchTile({
    super.key,
    required this.session,
    this.large = false,
  });

  final SessionController session;
  final bool large;

  @override
  State<AppRoleSwitchTile> createState() => _AppRoleSwitchTileState();
}

class _AppRoleSwitchTileState extends State<AppRoleSwitchTile> {
  bool _busy = false;

  bool get _isContractor => widget.session.role == UserRole.nhathau;

  Future<void> _switch() async {
    if (_busy) return;
    setState(() => _busy = true);
    final navigator = Navigator.of(context, rootNavigator: true);
    final target = _isContractor ? UserRole.ctv : UserRole.nhathau;
    try {
      final message = await widget.session.switchRole(target);
      navigator.popUntil((route) => route.isFirst);
      if (navigator.mounted) showAppSnackBar(navigator.context, message);
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } on Exception {
      if (mounted) showAppSnackBar(context, 'Chưa chuyển được, thử lại nhé.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppListTile(
    large: widget.large,
    leading: AppIcons.switchRole,
    leadingTone: widget.large ? null : AppTone.info,
    title:
        'Chuyển sang vai trò ${_isContractor ? 'Cộng tác viên' : 'Doanh nghiệp'}',
    subtitle: 'Dùng cùng số điện thoại, không cần đăng xuất',
    trailing: _busy
        ? const SizedBox.square(
            dimension: AppSize.icon,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : null,
    onTap: _busy ? null : _switch,
  );
}
