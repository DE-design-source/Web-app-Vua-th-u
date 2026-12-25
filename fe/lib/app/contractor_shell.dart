import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/feedback_prompt.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/app/support_watch.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_home_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
import 'package:buildmap/features/support/support_unread_controller.dart';
import 'package:buildmap/features/support/widgets/support_button.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Bốn tab của nhà thầu (Trang chủ, Dự án, Khám phá, Bản đồ), nút chụp hình ở giữa;
/// Tài khoản & cài đặt mở từ nút tròn ở đầu Trang chủ.
/// Lần đầu vào app (mỗi lần mở app) tự mở máy ảnh để tạo thói quen chụp nhật ký mỗi ngày.
/// Một tab có thay đổi (tạo, nhận dự án, chụp nhật ký...) thì mọi tab tải lại, giữ bộ lọc.
class ContractorShell extends StatefulWidget {
  const ContractorShell({super.key, required this.deps});

  final AppDeps deps;

  @override
  State<ContractorShell> createState() => _ContractorShellState();
}

class _ContractorShellState extends State<ContractorShell> {
  final ValueNotifier<int> _refresh = ValueNotifier<int>(0);
  late final SupportUnreadController _unread = SupportUnreadController(
    widget.deps.support,
  );
  final Set<int> _opened = {0};
  int _index = 0;
  bool _asked = false;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    widget.deps.ntTab.addListener(_onTabRequest);
    _unread
      ..addListener(_onUnread)
      ..start();
    if (!widget.deps.ntAutoCapture) return;
    widget.deps.ntAutoCapture = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_onCapture());
    });
  }

  @override
  void dispose() {
    widget.deps.ntTab.removeListener(_onTabRequest);
    _refresh.dispose();
    _unread.dispose();
    super.dispose();
  }

  void _onUnread() => unawaited(noticeSupportReply(context, _unread));

  void _onChanged() => _refresh.value++;

  /// Màn chụp mở từ trong dự án đã đóng về khung tab; mở tab được bấm.
  void _onTabRequest() {
    final index = widget.deps.ntTab.value;
    if (index == null || !mounted) return;
    widget.deps.ntTab.value = null;
    _onTab(index);
  }

  void _onTab(int index) {
    if (index == _index) {
      _onChanged();
      return;
    }
    setState(() {
      _opened.add(index);
      _index = index;
    });
  }

  /// Chỉ một màn chụp mở cùng lúc: nút giữa, thẻ ở Trang chủ và tự mở khi vào app.
  Future<void> _onCapture() async {
    if (_capturing) return;
    _capturing = true;
    final Object? done;
    try {
      done = await Navigator.pushNamed<Object?>(context, AppRoutes.ntCapture);
    } finally {
      _capturing = false;
    }
    if (!mounted) return;
    if (done is AppShellExit) {
      _onTab(done.index);
      return;
    }
    // Dự án có thể đã tạo trong lúc chụp dù tải lên lỗi hoặc rời màn: luôn tải lại.
    _onChanged();
    // Chụp xong mở "Báo cáo cho khách hàng" đè lên khung tab: không hỏi đánh giá đè lên đó.
    if (_asked || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _asked = true;
    await askFeedbackIfDue(context, widget.deps.feedback);
  }

  void _onFeedback() =>
      unawaited(openFeedbackSheet(context, widget.deps.feedback));

  void _onAccount() => unawaited(_openAccount());

  /// Đổi tên công ty, logo trong Cài đặt: về thì các tab tải lại.
  Future<void> _openAccount() async {
    final deps = widget.deps;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ContractorAccountPage(
          repo: deps.contractor,
          session: deps.session,
          settings: deps.contractorSettings,
          onFeedback: _onFeedback,
        ),
      ),
    );
    if (mounted) _onChanged();
  }

  Widget _lazy(int index, Widget Function() page) =>
      _opened.contains(index) ? page() : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return AppShell(
      index: _index,
      onChanged: _onTab,
      centerLabel: 'Chụp ảnh',
      centerIcon: AppIcons.camera,
      onCenter: () => unawaited(_onCapture()),
      tabs: [
        mainNavTabs[0].withPage(
          ContractorHomePage(
            repo: deps.contractor,
            onCapture: () => unawaited(_onCapture()),
            onOpenProjects: () => _onTab(1),
            refresh: _refresh,
            onChanged: _onChanged,
            onOpenAccount: _onAccount,
            support: SupportButton(
              unread: _unread,
              color: AppColors.of(context).onBrand,
              onPressed: () => unawaited(openSupport(context, _unread)),
            ),
          ),
        ),
        mainNavTabs[1].withPage(
          _lazy(
            1,
            () => ContractorProjectsPage(
              repo: deps.contractor,
              refresh: _refresh,
              onChanged: _onChanged,
            ),
          ),
        ),
        mainNavTabs[2].withPage(
          _lazy(
            2,
            () => ContractorExplorePage(
              repo: deps.contractor,
              location: deps.location,
              refresh: _refresh,
              onChanged: _onChanged,
            ),
          ),
        ),
        mainNavTabs[3].withPage(
          _lazy(
            3,
            () => ContractorExplorePage(
              repo: deps.contractor,
              location: deps.location,
              refresh: _refresh,
              onChanged: _onChanged,
              initialMap: true,
            ),
          ),
        ),
      ],
    );
  }
}
