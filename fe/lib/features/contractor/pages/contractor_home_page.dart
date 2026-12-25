import 'dart:async';

import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_controller.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/pages/contractor_report_pick_page.dart';
import 'package:buildmap/features/contractor/widgets/home_body.dart';
import 'package:buildmap/features/contractor/widgets/home_greeting.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Trang chủ nhà thầu: chụp nhật ký hôm nay, thẻ công ty, công trình của bạn.
class ContractorHomePage extends StatefulWidget {
  const ContractorHomePage({
    super.key,
    required this.repo,
    required this.onCapture,
    required this.onOpenProjects,
    this.refresh,
    this.onChanged,
    this.onOpenAccount,
    this.support,
    this.clock = DateTime.now,
  });

  final ContractorRepository repo;

  /// "Chụp nhật ký hôm nay": mở camera, chụp xong mới chọn dự án.
  final VoidCallback onCapture;

  /// "Xem tất cả": sang tab Dự án.
  final VoidCallback onOpenProjects;

  /// Báo tải lại (ví dụ sau khi chụp nhật ký từ nút giữa của khung).
  final Listenable? refresh;

  /// Báo khung đã có thay đổi (nhận công trình, đăng dự án, sửa trong chi tiết)
  /// để mọi tab tải lại qua [refresh]; không có thì chỉ trang này tải lại.
  final VoidCallback? onChanged;

  /// Nút tròn "Tài khoản & cài đặt" ở đầu trang; không có thì ẩn.
  final VoidCallback? onOpenAccount;

  /// Nút "Hỗ trợ" (chấm đỏ khi có trả lời) do `app/` dựng, đặt trước nút Tài khoản.
  final Widget? support;
  final DateTime Function() clock;

  @override
  State<ContractorHomePage> createState() => _ContractorHomePageState();
}

class _ContractorHomePageState extends State<ContractorHomePage>
    with WidgetsBindingObserver {
  late final ContractorHomeController _controller = ContractorHomeController(
    widget.repo,
  );
  late DateTime _now = widget.clock();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.refresh?.addListener(_onRefresh);
    unawaited(_controller.load());
  }

  @override
  void didUpdateWidget(ContractorHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refresh != widget.refresh) {
      oldWidget.refresh?.removeListener(_onRefresh);
      widget.refresh?.addListener(_onRefresh);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.refresh?.removeListener(_onRefresh);
    _controller.dispose();
    super.dispose();
  }

  /// App để nền qua đêm: mở lại thì đổi ngày, lời chào, nhãn "Cập nhật hôm nay"; sang ngày mới thì tải lại.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final newDay = homeToday(_now) != homeToday(widget.clock());
    setState(() {});
    if (newDay) _onRefresh();
  }

  void _onRefresh() => unawaited(_controller.load());

  void _changed() {
    final onChanged = widget.onChanged;
    if (onChanged == null) {
      _onRefresh();
    } else {
      onChanged();
    }
  }

  Future<void> _onOpenProject(int id) async {
    await Navigator.pushNamed(context, AppRoutes.ntProject(id));
    _changed();
  }

  Future<void> _onNewProject() async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.ntProjectNew,
    );
    if (saved != null) _changed();
  }

  Future<void> _onReport() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) =>
          ContractorReportPickPage(repo: widget.repo, clock: widget.clock),
    ),
  );

  Future<void> _onAddName() async {
    await Navigator.pushNamed<Object?>(context, AppRoutes.ntProfile);
    if (mounted) _changed();
  }

  /// Chụp nhật ký cho công trình; công trình chỉ thành dự án khi gửi nhật ký.
  Future<void> _onClaim(NtSite site) async {
    await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.ntCaptureForSite(site.id),
      arguments: site,
    );
    _changed();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    final now = _now = widget.clock();
    final onOpenAccount = widget.onOpenAccount;
    return AppPage(
      title: 'Vua Thầu Map',
      showLogo: true,
      band: true,
      header: HomeGreeting(now: now),
      headerHeight: homeGreetingHeight(MediaQuery.textScalerOf(context)),
      actions: [
        ?widget.support,
        if (onOpenAccount != null)
          AppIconButton(
            icon: AppIcons.account,
            label: 'Tài khoản & cài đặt',
            color: AppColors.of(context).onBrand,
            onPressed: onOpenAccount,
          ),
      ],
      body: HomeBody(
        controller: _controller,
        repo: widget.repo,
        now: now,
        actions: HomeActions(
          onCapture: widget.onCapture,
          onOpenProjects: widget.onOpenProjects,
          onOpenProject: (id) => unawaited(_onOpenProject(id)),
          onNewProject: () => unawaited(_onNewProject()),
          onReport: () => unawaited(_onReport()),
          onClaim: (site) => unawaited(_onClaim(site)),
          onSiteClosed: _changed,
          onAddName: () => unawaited(_onAddName()),
        ),
      ),
    );
  }
}
