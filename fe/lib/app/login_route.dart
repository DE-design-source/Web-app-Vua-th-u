import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/features/auth/auth_controller.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/pages/login_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Trang `/login`: vào phiên xong thì đóng chính nó và các trang đăng ký mở từ đây,
/// để `await Navigator.pushNamed(context, AppRoutes.login)` của nơi mở trả về.
class LoginRoute extends StatefulWidget {
  const LoginRoute({super.key, required this.deps, this.link});

  final AppDeps deps;

  /// Link web `?as=...&phone=...`: đăng nhập xong thì về hẳn trang gốc.
  final LoginLinkModel? link;

  @override
  State<LoginRoute> createState() => _LoginRouteState();
}

class _LoginRouteState extends State<LoginRoute> {
  late final AuthController _auth = AuthController(
    widget.deps.auth,
    widget.deps.session,
    role: widget.link?.role ?? widget.deps.session.lastRole,
  );
  ModalRoute<Object?>? _route;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    widget.deps.session.addListener(_onSession);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    widget.deps.session
      ..removeListener(_onSession)
      // Câu báo (hết phiên, bị khoá) đã hiện ở lần mở này: lần sau không hiện lại.
      ..clearNotice();
    _auth.dispose();
    super.dispose();
  }

  void _onSession() {
    final route = _route;
    if (_closed || route == null || !mounted) return;
    if (widget.deps.session.status != SessionStatus.signedIn) return;
    _closed = true;
    showAppSuccess(context, 'Đăng nhập thành công.');
    final navigator = Navigator.of(context);
    // Tài khoản thẩm định viên (admin tạo bằng SĐT): mở thẳng mục Thẩm định, trừ khi người dùng bấm
    // "Chọn Cộng tác viên" (phần CTV vẫn dùng như thường).
    final appraise =
        (_auth.role == UserRole.appraiser || !_auth.pickedCtv) &&
        (widget.deps.session.me?.user.canAppraise ?? false);
    if (widget.link != null) {
      navigator.popUntil((r) => r.isFirst);
    } else {
      navigator.popUntil((r) => r == route);
      if (!route.isFirst) navigator.pop();
    }
    if (appraise) unawaited(navigator.pushNamed(AppRoutes.appraisals));
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.deps.session;
    return LoginPage(
      controller: _auth,
      initialPhone: switch (widget.link?.phone) {
        final String phone when phone.isNotEmpty => phone,
        _ => session.lastPhone,
      },
      notice: session.notice,
      ntForm: session.config?.ntForm ?? '',
      autoSubmit: widget.link?.autoSubmit ?? false,
    );
  }
}
