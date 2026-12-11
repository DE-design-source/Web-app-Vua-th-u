import 'package:buildmap/shared/ui/app_keyboard_done.dart';
import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/app_router.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class BuildMapApp extends StatefulWidget {
  const BuildMapApp({super.key, required this.deps});

  final AppDeps deps;

  @override
  State<BuildMapApp> createState() => _BuildMapAppState();
}

class _BuildMapAppState extends State<BuildMapApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.deps.session.addListener(_onSession);
    widget.deps.session.start();
  }

  @override
  void dispose() {
    widget.deps.session.removeListener(_onSession);
    super.dispose();
  }

  /// Đăng xuất hoặc hết phiên khi đang ở trang con: về trang gốc (chế độ khách).
  void _onSession() {
    if (widget.deps.session.status != SessionStatus.signedOut) return;
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vua Thầu Map',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigator,
    theme: AppTheme.light,
    // Chỉ nền trắng (09/12/2026): điện thoại bật chế độ tối không đổi app sang nền đen.
    themeMode: ThemeMode.light,
    initialRoute: initialRoute,
    onGenerateInitialRoutes: (_) => buildInitialRoutes(widget.deps),
    onGenerateRoute: (settings) => buildRoute(widget.deps, settings),
    // Ô số, số điện thoại: thanh "Xong" trên bàn phím số để đóng bàn phím.
    builder: (context, child) =>
        AppKeyboardDone(child: child ?? const SizedBox.shrink()),
  );
}
