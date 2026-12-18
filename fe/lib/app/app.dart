import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:buildmap/shared/layout/phone_frame.dart';
import 'package:buildmap/shared/ui/app_notice.dart';
import 'package:material_ui/material_ui.dart';

class BuildMapApp extends StatefulWidget {
  const BuildMapApp({super.key, required this.deps});

  final AppDeps deps;

  @override
  State<BuildMapApp> createState() => _BuildMapAppState();
}

class _BuildMapAppState extends State<BuildMapApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  SessionStatus? _last;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.deps.session.addListener(_onSession);
    widget.deps.session.start();
    if (widget.deps.usage != null) {
      _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    widget.deps.session.removeListener(_onSession);
    super.dispose();
  }

  /// Báo dùng app: về màn hình là mở, ẩn / xuống nền / bị đóng là đóng.
  /// `inactive` (kéo thanh thông báo, hộp xin quyền) vẫn tính là đang dùng.
  void _onLifecycle(AppLifecycleState state) {
    final usage = widget.deps.usage;
    if (usage == null) return;
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(usage.resume());
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        unawaited(usage.pause());
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Đăng xuất hoặc hết phiên khi đang ở trang con: về trang gốc (chế độ khách).
  /// Hết phiên giữa chừng thì giữ màn chụp (CTV, nhà thầu), trang hồ sơ, trang ngân hàng để
  /// không mất ảnh, chữ chưa gửi: bấm gửi sẽ mời đăng nhập lại rồi gửi tiếp.
  void _onSession() {
    final session = widget.deps.session;
    final status = session.status;
    // Báo mở app khi đã đọc xong token trên máy: máy được gắn với tài khoản ngay lần mở đầu.
    if (status != SessionStatus.starting) {
      final usage = widget.deps.usage;
      if (usage != null) unawaited(usage.start());
    }
    final changed = status != _last;
    _last = status;
    if (!changed || status != SessionStatus.signedOut) return;
    final keepCapture = session.expired;
    _navigator.currentState?.popUntil(
      (route) =>
          route.isFirst || (keepCapture && keepsOnExpiry(route.settings.name)),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vua Thầu Map',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigator,
    theme: AppTheme.light,
    // Chỉ nền trắng (09/12/2026): điện thoại bật chế độ tối không đổi app sang nền đen.
    themeMode: ThemeMode.light,
    // trình duyệt máy tính: app trong khung bề ngang điện thoại, không kéo giãn (PhoneFrame)
    builder: (context, child) => PhoneFrame(
      child: AppNoticeHost(child: child ?? const SizedBox.shrink()),
    ),
    initialRoute: initialRoute,
    onGenerateInitialRoutes: (_) => buildInitialRoutes(widget.deps),
    onGenerateRoute: (settings) => buildRoute(widget.deps, settings),
  );
}
