import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/feedback_prompt.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/pages/contractor_account_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_explore_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_home_page.dart';
import 'package:buildmap/features/contractor/pages/contractor_projects_page.dart';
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
  final Set<int> _opened = {0};
  int _index = 0;
  bool _asked = false;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    if (!widget.deps.ntAutoCapture) return;
    widget.deps.ntAutoCapture = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_onCapture());
    });
  }

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  void _onChanged() => _refresh.value++;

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
    if (done == true) _onChanged();
    if (_asked) return;
    _asked = true;
    await askFeedbackIfDue(context, widget.deps.feedback);
  }

  void _onFeedback() =>
      unawaited(openFeedbackSheet(context, widget.deps.feedback));

  void _onAccount() {
    final deps = widget.deps;
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ContractorAccountPage(
            repo: deps.contractor,
            session: deps.session,
            settings: deps.contractorSettings,
            onFeedback: _onFeedback,
          ),
        ),
      ),
    );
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
        AppTab(
          label: 'Trang chủ',
          icon: AppIcons.dossier,
          activeIcon: AppIcons.dossierActive,
          page: ContractorHomePage(
            repo: deps.contractor,
            onCapture: () => unawaited(_onCapture()),
            onOpenProjects: () => _onTab(1),
            refresh: _refresh,
            onChanged: _onChanged,
            onOpenAccount: _onAccount,
          ),
        ),
        AppTab(
          label: 'Dự án',
          icon: AppIcons.stage,
          activeIcon: AppIcons.stage,
          page: _lazy(
            1,
            () => ContractorProjectsPage(
              repo: deps.contractor,
              refresh: _refresh,
              onChanged: _onChanged,
            ),
          ),
        ),
        AppTab(
          label: 'Khám phá',
          icon: AppIcons.explore,
          activeIcon: AppIcons.exploreActive,
          page: _lazy(
            2,
            () => ContractorExplorePage(
              repo: deps.contractor,
              location: deps.location,
              refresh: _refresh,
            ),
          ),
        ),
        AppTab(
          label: 'Bản đồ',
          icon: AppIcons.map,
          activeIcon: AppIcons.mapActive,
          page: _lazy(
            3,
            () => ContractorExplorePage(
              repo: deps.contractor,
              location: deps.location,
              refresh: _refresh,
              initialMap: true,
            ),
          ),
        ),
      ],
    );
  }
}
