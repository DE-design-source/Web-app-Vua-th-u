import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/contractor_shell.dart';
import 'package:buildmap/app/home_shell.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/features/auth/login_link_model.dart';
import 'package:buildmap/features/auth/login_link_source.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Chọn màn hình gốc theo phiên đăng nhập; chưa đăng nhập thì vào chế độ khách.
class AppGate extends StatefulWidget {
  const AppGate({super.key, required this.deps, this.link});

  final AppDeps deps;

  /// Link mở app; null thì trên web đọc link (`?as=...`, SĐT qua sessionStorage) rồi xoá khỏi thanh địa chỉ.
  final LoginLinkModel? link;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  /// Dùng 1 lần: đã mở trang đăng nhập (hoặc lỗi khởi động) thì bỏ, đăng xuất không tự gửi lại.
  LoginLinkModel? _link;
  SessionStatus? _last;

  @override
  void initState() {
    super.initState();
    _link =
        widget.link ??
        (kIsWeb ? LoginLinkModel.fromQuery(readLoginLink()) : null);
    widget.deps.session.addListener(_onSession);
    _onSession();
  }

  @override
  void dispose() {
    widget.deps.session.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    final session = widget.deps.session;
    final status = session.status;
    final changed = status != _last;
    _last = status;
    if (status == SessionStatus.signedIn || status == SessionStatus.signedOut) {
      _openSite();
    }
    // Đã qua trạng thái chưa đăng nhập: lần vào CTV / nhà thầu sau không phải mở app với phiên sẵn có,
    // vừa đăng nhập / đăng ký xong thì vào Trang chủ, không tự mở máy ảnh.
    if (status == SessionStatus.signedOut) {
      widget.deps
        ..ctvAutoCapture = false
        ..ntAutoCapture = false;
    }
    switch (status) {
      case SessionStatus.signedIn:
        _link = null;
        widget.deps.guestAutoCapture = false;
        if (changed && session.offline) _onOffline();
      case SessionStatus.failed:
        _link = null;
      case SessionStatus.signedOut when changed:
        _onSignedOut(session.notice);
      case SessionStatus.signedOut || SessionStatus.starting:
        return;
    }
  }

  /// Link `/app/?site=<id>`: chỉ AppGate ở trang gốc mở trang công trình, 1 lần.
  void _openSite() {
    final id = widget.deps.openSite;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isFirst ?? true)) return;
      if (widget.deps.openSite != id) return;
      widget.deps.openSite = null;
      unawaited(Navigator.pushNamed(context, AppRoutes.publicSite(id)));
    });
  }

  /// Mở app khi mất mạng mà còn phiên và bản nhớ: vào app như thường, báo đang ngoại tuyến.
  void _onOffline() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isFirst ?? true)) return;
      showAppSnackBar(context, SessionController.offlineNotice);
    });
  }

  /// Chỉ AppGate ở trang gốc mở link đăng nhập hoặc báo hết phiên.
  void _onSignedOut(String notice) {
    final link = _link;
    _link = null;
    // Vào bằng link đăng nhập: không tự mở máy ảnh (tránh xin quyền dưới trang đăng nhập).
    if (link != null) widget.deps.guestAutoCapture = false;
    if (link == null && notice.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(ModalRoute.of(context)?.isFirst ?? true)) return;
      if (link == null) {
        showAppSnackBar(context, notice);
        return;
      }
      // Sau các việc mở trang khác của khung hình đầu (vd tự mở máy ảnh),
      // để trang đăng nhập nằm trên cùng.
      scheduleMicrotask(() {
        if (!mounted) return;
        unawaited(
          Navigator.pushNamed(context, AppRoutes.login, arguments: link),
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.deps.session;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => switch (session.status) {
        SessionStatus.starting => const AppPage(
          title: 'Vua Thầu Map',
          showLogo: true,
          body: AppLoading(),
        ),
        SessionStatus.failed => AppPage(
          title: 'Vua Thầu Map',
          showLogo: true,
          body: AppEmptyState.error(session.error, onRetry: session.start),
        ),
        SessionStatus.signedOut => HomeShell(
          key: const ValueKey('guest'),
          deps: widget.deps,
          guest: true,
        ),
        SessionStatus.signedIn when session.me?.user.isContractor ?? false =>
          ContractorShell(deps: widget.deps),
        SessionStatus.signedIn => HomeShell(
          key: const ValueKey('ctv'),
          deps: widget.deps,
        ),
      },
    );
  }
}
