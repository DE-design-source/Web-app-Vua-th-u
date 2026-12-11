import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/pages/contractor_owner_report_page.dart';
import 'package:buildmap/features/contractor/widgets/explore_map.dart';
import 'package:buildmap/features/contractor/widgets/explore_panel.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:material_ui/material_ui.dart';

/// Khám phá: tin thi công gần đây của các nhà thầu trên Vua Thầu, hoặc bản đồ dự án của tôi.
class ContractorExplorePage extends StatefulWidget {
  const ContractorExplorePage({
    super.key,
    required this.repo,
    required this.location,
    this.open = openExternalUrl,
    this.refresh,
    this.onChanged,
    this.tileUrl = Env.mapTileUrl,
    this.initialMap = false,
    this.guest = false,
  });

  final ContractorRepository repo;
  final LocationService location;
  final NtUrlOpener open;

  /// Báo thì tải lại tin mới và bản đồ.
  final Listenable? refresh;

  /// Mở dự án từ bản đồ rồi quay về (có thể đã xoá, hoàn thành): báo các tab khác tải lại.
  final VoidCallback? onChanged;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  /// Mở sẵn "Bản đồ" (tab Bản đồ) thay cho "Tin mới".
  final bool initialMap;

  /// Khách chưa đăng nhập: tin công khai, không có "Xem bản đồ" dự án của tôi.
  final bool guest;

  @override
  State<ContractorExplorePage> createState() => _ContractorExplorePageState();
}

class _ContractorExplorePageState extends State<ContractorExplorePage> {
  late final ContractorExploreController _controller =
      ContractorExploreController(
        widget.repo,
        widget.location,
        showMap: widget.initialMap,
        guest: widget.guest,
      );
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.refresh?.addListener(_onRefresh);
    _query.addListener(_onQuery);
    unawaited(_controller.load());
    if (widget.initialMap) unawaited(_controller.loadMap());
  }

  @override
  void didUpdateWidget(ContractorExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refresh == widget.refresh) return;
    oldWidget.refresh?.removeListener(_onRefresh);
    widget.refresh?.addListener(_onRefresh);
  }

  @override
  void dispose() {
    widget.refresh?.removeListener(_onRefresh);
    _controller.dispose();
    _query.dispose();
    super.dispose();
  }

  void _onRefresh() => unawaited(_controller.refresh());

  void _onQuery() {
    if (_query.text != _controller.query) _controller.search(_query.text);
  }

  void _onOpenProject(NtProject project) => unawaited(_openProject(project.id));

  Future<void> _openProject(int id) async {
    await Navigator.pushNamed(context, AppRoutes.ntProject(id));
    if (!mounted) return;
    // Có [onChanged] thì khung tab báo [refresh]: mọi tab (cả bản đồ này) tải lại.
    final changed = widget.onChanged;
    if (changed != null) return changed();
    await _controller.loadMap();
  }

  void _onPortfolio(NtExploreItem item) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ContractorOwnerReportPage(
          repo: widget.repo,
          portfolio: item.portfolio,
          project: item.project,
          open: widget.open,
        ),
      ),
    ),
  );

  void _onOpen(Uri uri, String failure) => unawaited(_open(uri, failure));

  Future<void> _open(Uri uri, String failure) async {
    final opened = await widget.open(uri);
    if (!opened && mounted) showAppSnackBar(context, failure);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final controller = _controller;
      return AppPage(
        title: widget.initialMap ? 'Bản đồ' : 'Khám phá',
        subtitle: !widget.initialMap
            ? 'Hoạt động gần bạn'
            : controller.mapLoaded
            ? '${controller.located.length} dự án có vị trí GPS'
            : 'Các dự án của bạn',
        showLogo: true,
        // Thiết kế "App - Khám phá": ô tìm nằm trong dải xanh đầu trang.
        header: controller.showMap
            ? null
            : AppMapSearchBar(
                controller: _query,
                hint: 'Tìm nhà thầu, dự án, khu vực…',
                onSearch: controller.submit,
                onBrand: true,
              ),
        body: IndexedStack(
          index: controller.showMap ? 1 : 0,
          children: [
            ExplorePanel(
              controller: controller,
              repo: widget.repo,
              onOpen: _onOpen,
              onPortfolio: _onPortfolio,
              showMapLink: !widget.guest,
            ),
            if (controller.showMap || controller.mapLoaded)
              ExploreMap(
                controller: controller,
                tileUrl: widget.tileUrl,
                onOpen: _onOpenProject,
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      );
    },
  );
}
