import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_home_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_projects_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/project_icons.dart';
import 'package:buildmap/features/contractor/widgets/project_list_body.dart';
import 'package:buildmap/features/contractor/widgets/project_map.dart';
import 'package:buildmap/features/contractor/widgets/project_share.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tab "Dự án": hồ sơ năng lực, lọc theo tình trạng, xem dạng lưới hoặc bản đồ.
class ContractorProjectsPage extends StatefulWidget {
  const ContractorProjectsPage({
    super.key,
    required this.repo,
    this.refresh,
    this.onChanged,
    this.tileUrl = Env.mapTileUrl,
  });

  final ContractorRepository repo;

  /// Báo tải lại (thay đổi từ tab khác); giữ nguyên bộ lọc và chế độ xem.
  final Listenable? refresh;

  /// Báo khung đã có thay đổi để mọi tab tải lại; không có thì chỉ trang này tải lại.
  final VoidCallback? onChanged;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  @override
  State<ContractorProjectsPage> createState() => _ContractorProjectsPageState();
}

class _ContractorProjectsPageState extends State<ContractorProjectsPage> {
  late final ContractorProjectsController _controller =
      ContractorProjectsController(widget.repo);

  @override
  void initState() {
    super.initState();
    widget.refresh?.addListener(_onRefresh);
    unawaited(_controller.load());
  }

  @override
  void didUpdateWidget(ContractorProjectsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refresh != widget.refresh) {
      oldWidget.refresh?.removeListener(_onRefresh);
      widget.refresh?.addListener(_onRefresh);
    }
  }

  @override
  void dispose() {
    widget.refresh?.removeListener(_onRefresh);
    _controller.dispose();
    super.dispose();
  }

  void _onRefresh() => unawaited(_controller.load());

  void _changed() {
    if (!mounted) return;
    final onChanged = widget.onChanged;
    if (onChanged == null) {
      _onRefresh();
    } else {
      onChanged();
    }
  }

  Future<void> _push(String route) async {
    await Navigator.pushNamed(context, route);
    _changed();
  }

  Future<void> _onOpen(NtProject project) =>
      _push(AppRoutes.ntProject(project.id));

  Future<void> _onCreate() async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.ntProjectNew,
    );
    if (saved != null) _changed();
  }

  Future<void> _onShare() async {
    final text = await _controller.portfolioText();
    if (!mounted) return;
    if (text == null) {
      showAppSnackBar(context, _controller.actionError);
      return;
    }
    await sharePortfolioText(context, text);
  }

  Future<void> _onShoot(NtSite site) async {
    final projectId = await _controller.claimSite(site.id);
    if (!mounted) return;
    if (projectId == null) {
      showAppSnackBar(context, _controller.actionError);
      return;
    }
    await _push(AppRoutes.ntCaptureFor(projectId));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      return AppPage(
        title: 'Dự án',
        subtitle: 'Hồ sơ năng lực của bạn',
        showLogo: true,
        actions: [
          AppIconButton(
            icon: controller.showMap ? ProjectIcons.list : AppIcons.map,
            label: controller.showMap
                ? 'Xem danh sách dự án'
                : 'Xem bản đồ dự án',
            onPressed: controller.toggleMap,
          ),
          AppIconButton(
            icon: ProjectIcons.share,
            label: 'Chia sẻ hồ sơ năng lực',
            onPressed: controller.busy ? null : _onShare,
          ),
        ],
        floating: controller.showMap
            ? null
            : AppFloatingButton(
                label: 'Tạo dự án',
                icon: AppIcons.add,
                onPressed: _onCreate,
              ),
        body: controller.loading
            ? const AppLoading()
            : controller.home == null
            ? AppEmptyState.error(controller.error, onRetry: controller.load)
            : controller.showMap
            ? ProjectMap(
                projects: controller.located,
                tileUrl: widget.tileUrl,
                onOpen: _onOpen,
              )
            : RefreshIndicator(
                onRefresh: controller.load,
                color: AppColors.of(context).primary,
                child: ProjectListBody(
                  controller: controller,
                  onOpen: _onOpen,
                  onCreate: _onCreate,
                  onShoot: _onShoot,
                ),
              ),
      );
    },
  );
}
