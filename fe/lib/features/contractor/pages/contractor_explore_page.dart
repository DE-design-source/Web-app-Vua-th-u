import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/contractor/contractor_explore_controller.dart';
import 'package:buildmap/features/contractor/contractor_links.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/features/contractor/widgets/explore_map.dart';
import 'package:buildmap/features/contractor/widgets/explore_panel.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:material_ui/material_ui.dart';

/// Khám phá: tin thi công gần đây của các nhà thầu trên Vua Thầu, hoặc bản đồ dự án của tôi.
class ContractorExplorePage extends StatefulWidget {
  const ContractorExplorePage({
    super.key,
    required this.repo,
    required this.location,
    this.open = openExternalUrl,
    this.refresh,
    this.tileUrl = Env.mapTileUrl,
  });

  final ContractorRepository repo;
  final LocationService location;
  final NtUrlOpener open;

  /// Báo thì tải lại tin mới và bản đồ.
  final Listenable? refresh;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  @override
  State<ContractorExplorePage> createState() => _ContractorExplorePageState();
}

class _ContractorExplorePageState extends State<ContractorExplorePage> {
  late final ContractorExploreController _controller =
      ContractorExploreController(widget.repo, widget.location);
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.refresh?.addListener(_onRefresh);
    unawaited(_controller.load());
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

  void _onOpenProject(NtProject project) => unawaited(_openProject(project.id));

  Future<void> _openProject(int id) async {
    await Navigator.pushNamed(context, AppRoutes.ntProject(id));
    if (mounted) await _controller.loadMap();
  }

  void _onOpen(Uri uri, String failure) => unawaited(_open(uri, failure));

  Future<void> _open(Uri uri, String failure) async {
    final opened = await widget.open(uri);
    if (!opened && mounted) showAppSnackBar(context, failure);
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Khám phá',
    subtitle: 'Nhà thầu đang thi công gần đây',
    showLogo: true,
    body: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        return Column(
          children: [
            ExploreModeBar(
              showMap: controller.showMap,
              onChanged: controller.setMap,
            ),
            Expanded(
              child: IndexedStack(
                index: controller.showMap ? 1 : 0,
                children: [
                  ExplorePanel(
                    controller: controller,
                    query: _query,
                    repo: widget.repo,
                    onOpen: _onOpen,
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
            ),
          ],
        );
      },
    ),
  );
}
