import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/session_controller.dart';
import 'package:buildmap/app/feedback_prompt.dart';
import 'package:buildmap/app/guest_tabs.dart';
import 'package:buildmap/app/pending_media_hint.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/app/support_watch.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/features/dossier/dossier_list_controller.dart';
import 'package:buildmap/features/dossier/pages/dossier_list_page.dart';
import 'package:buildmap/features/site/pages/site_map_page.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/support/support_unread_controller.dart';
import 'package:buildmap/features/support/widgets/support_button.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Hai tab chính của cộng tác viên, nút chụp hình ở giữa; khách có 4 tab như khung nhà thầu.
/// [guest]: chưa đăng nhập, cùng giao diện; vào là mở máy ảnh, tab Hồ sơ mời đăng nhập.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.deps, this.guest = false});

  final AppDeps deps;
  final bool guest;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  /// Còn hồ sơ chờ gửi thì cứ chừng này thử gửi lại (web không báo chắc khi có mạng lại).
  static const Duration _outboxEvery = Duration(seconds: 30);

  late final DossierListController _dossiers = DossierListController(
    widget.deps.dossiers,
  );
  late final SiteMapController _sites = SiteMapController(
    widget.deps.sites,
    widget.deps.location,
    guest: widget.guest,
  );
  late final SupportUnreadController _unread = SupportUnreadController(
    widget.deps.support,
  );
  final Set<int> _opened = {0};
  int _index = 0;
  bool _asked = false;
  bool _capturing = false;
  Timer? _outboxTimer;

  @override
  void initState() {
    super.initState();
    widget.deps.homeTab.addListener(_onTabRequest);
    if (!widget.guest) {
      widget.deps.dossiersChanged.addListener(_onDataChanged);
      unawaited(_dossiers.load());
      unawaited(remindPendingMedia(context, widget.deps.pendingMedia));
      WidgetsBinding.instance.addObserver(this);
      _outboxTimer = Timer.periodic(_outboxEvery, (_) => _sendOutbox(true));
      _sendOutbox();
      _unread
        ..addListener(_onUnread)
        ..start();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoCapture());
  }

  /// Chỉ khung ở trang gốc, lần mở app đầu tiên (không mở lại khi đăng xuất, hết phiên).
  /// CTV: chỉ khi mở app đã sẵn phiên đăng nhập (giống nhà thầu), không mở khi vừa đăng nhập xong.
  void _autoCapture() {
    final deps = widget.deps;
    final enabled = widget.guest ? deps.guestAutoCapture : deps.ctvAutoCapture;
    if (!mounted || !enabled) return;
    if (!(ModalRoute.of(context)?.isFirst ?? false)) return;
    deps.guestAutoCapture = false;
    deps.ctvAutoCapture = false;
    unawaited(_onCapture());
  }

  /// [onlyWaiting]: chỉ gửi khi đang có hồ sơ chờ (lượt hẹn giờ).
  void _sendOutbox([bool onlyWaiting = false]) {
    final outbox = widget.deps.outbox;
    if (onlyWaiting && outbox.items.isEmpty) return;
    unawaited(outbox.send());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _sendOutbox();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _outboxTimer?.cancel();
    widget.deps.homeTab.removeListener(_onTabRequest);
    widget.deps.dossiersChanged.removeListener(_onDataChanged);
    _dossiers.dispose();
    _sites.dispose();
    _unread.dispose();
    super.dispose();
  }

  int get _mapIndex => widget.guest ? guestMapTab : 1;

  void _onTabRequest() {
    final index = widget.deps.homeTab.value;
    if (index == null || !mounted) return;
    widget.deps.homeTab.value = null;
    _onTab(index);
  }

  void _onTab(int index) {
    final reopened = !_opened.add(index);
    setState(() => _index = index);
    if (!reopened) return;
    if (index == _mapIndex) {
      unawaited(_sites.load());
    } else if (!widget.guest) {
      unawaited(_dossiers.load());
    }
  }

  /// Chỉ một màn chụp mở cùng lúc (nút giữa và tự mở khi khách vào app).
  /// Khách đăng nhập khi gửi thì cây này bị thay, nên giữ sẵn [NavigatorState].
  Future<void> _onCapture() async {
    if (_capturing) return;
    _capturing = true;
    final navigator = Navigator.of(context);
    final Object? id;
    try {
      id = await navigator.pushNamed<Object?>(AppRoutes.capture);
    } finally {
      _capturing = false;
    }
    if (id is AppShellExit) {
      if (mounted) {
        _onTab(id.index);
      } else {
        widget.deps.homeTab
          ..value = null
          ..value = id.index;
      }
      return;
    }
    final signedIn = widget.deps.session.status == SessionStatus.signedIn;
    if (id is int && signedIn) {
      await navigator.pushNamed<Object?>(AppRoutes.dossier(id));
    }
    if (mounted) {
      _onDataChanged();
    } else if (id is int && signedIn) {
      // Khung khách đã được thay bằng khung CTV: báo khung mới tải lại.
      widget.deps.dossiersChanged.value++;
    }
  }

  void _onLogin() => unawaited(Navigator.pushNamed(context, AppRoutes.login));

  void _onDataChanged() {
    if (!widget.guest) unawaited(_dossiers.load());
    if (_opened.contains(_mapIndex)) unawaited(_sites.load());
    if (!widget.guest) unawaited(_askFeedback());
  }

  Future<void> _askFeedback() async {
    if (_asked) return;
    _asked = true;
    await askFeedbackIfDue(context, widget.deps.feedback);
  }

  void _onUnread() => unawaited(noticeSupportReply(context, _unread));

  @override
  Widget build(BuildContext context) {
    final session = widget.deps.session;
    final me = widget.guest ? null : session.me;
    final config = session.config;
    if (config == null || (me == null && !widget.guest)) {
      return const AppLoading();
    }
    final map = _opened.contains(_mapIndex)
        ? SiteMapPage(
            controller: _sites,
            config: config,
            onChanged: _onDataChanged,
            guest: widget.guest,
          )
        : const SizedBox.shrink();
    return ListenableBuilder(
      listenable: _dossiers,
      builder: (context, _) => AppShell(
        index: _index,
        onChanged: _onTab,
        centerLabel: me == null ? 'Chụp ảnh' : 'Chụp hình',
        centerIcon: AppIcons.camera,
        onCenter: () => unawaited(_onCapture()),
        tabs: me == null
            ? guestTabs(
                onLogin: _onLogin,
                explore: _opened.contains(guestExploreTab)
                    ? ContractorExplorePage(
                        repo: widget.deps.contractor,
                        location: widget.deps.location,
                        guest: true,
                      )
                    : const SizedBox.shrink(),
                map: map,
              )
            : [
                ctvNavTabs[0].withPage(
                  DossierListPage(
                    controller: _dossiers,
                    repository: widget.deps.dossiers,
                    config: config,
                    userName: me.user.name,
                    onChanged: _onDataChanged,
                    onCapture: () => unawaited(_onCapture()),
                    outbox: widget.deps.outbox,
                    support: SupportButton(
                      unread: _unread,
                      onPressed: () => unawaited(openSupport(context, _unread)),
                    ),
                  ),
                  badge: _dossiers.summary?.todo ?? me.todo,
                ),
                ctvNavTabs[1].withPage(map),
              ],
      ),
    );
  }
}
