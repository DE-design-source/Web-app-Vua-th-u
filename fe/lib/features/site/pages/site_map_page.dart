import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/core/session/app_config_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_camera.dart';
import 'package:buildmap/features/site/site_map_controller.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/features/site/site_search_model.dart';
import 'package:buildmap/features/site/widgets/site_filter_bar.dart';
import 'package:buildmap/features/site/widgets/site_map_actions.dart';
import 'package:buildmap/features/site/widgets/site_markers.dart';
import 'package:buildmap/features/site/widgets/site_search_circle.dart';
import 'package:buildmap/features/site/widgets/site_search_panel.dart';
import 'package:buildmap/features/site/widgets/site_sheet.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

class SiteMapPage extends StatefulWidget {
  const SiteMapPage({
    super.key,
    required this.controller,
    required this.config,
    required this.onChanged,
    this.tileUrl = Env.mapTileUrl,
    this.guest = false,
  });

  final SiteMapController controller;
  final AppConfigModel config;
  final VoidCallback onChanged;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  /// Chưa đăng nhập: bản đồ công khai, nút Đăng nhập thay cho Thu nhập / Tài khoản.
  final bool guest;

  @override
  State<SiteMapPage> createState() => _SiteMapPageState();
}

class _SiteMapPageState extends State<SiteMapPage> {
  final MapController _map = MapController();
  final TextEditingController _query = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.load());
  }

  @override
  void dispose() {
    _map.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _onLocate() async {
    final message = await widget.controller.locate();
    if (!mounted) return;
    final me = widget.controller.me;
    if (message.isNotEmpty) showAppSnackBar(context, message);
    if (me != null) _map.move(LatLng(me.lat, me.lng), SiteCamera.streetZoom);
  }

  Future<void> _onFind(String query) async {
    FocusScope.of(context).unfocus();
    final message = await widget.controller.find(query);
    if (!mounted) return;
    if (message.isNotEmpty) showAppSnackBar(context, message);
    _fitPlace();
  }

  void _onPick(SitePlaceModel place) {
    widget.controller.pick(place);
    _fitPlace();
  }

  void _onRadius(int radius) {
    widget.controller.setRadius(radius);
    _fitPlace();
  }

  /// Vòng bán kính vừa màn hình.
  void _fitPlace() {
    final place = widget.controller.place;
    if (place == null) return;
    const distance = Distance();
    final center = LatLng(place.lat, place.lng);
    final r = widget.controller.radius.toDouble();
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          for (final bearing in [0.0, 90.0, 180.0, 270.0])
            distance.offset(center, r, bearing),
        ],
        padding: const EdgeInsets.all(AppSpace.s6),
      ),
    );
  }

  Future<void> _onOpen(MySiteModel site) async {
    final open = await showAppBottomSheet<bool>(
      context,
      builder: (_) => SiteSheet(
        site: site,
        status: widget.config.status(site.status),
        me: widget.controller.me,
      ),
    );
    if (open != true || !mounted) return;
    await Navigator.pushNamed(context, AppRoutes.dossier(site.id));
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final data = controller.data;
      return AppPage(
        title: 'Bản đồ công trình',
        showLogo: true,
        subtitle: widget.guest
            ? 'Công trình đã có người chụp'
            : 'Của bạn và nơi đã có người chụp',
        actions: [SiteMapActions(guest: widget.guest)],
        body: controller.loading
            ? const AppLoading()
            : data == null
            ? AppEmptyState.error(controller.error, onRetry: controller.load)
            : _content(data),
      );
    },
  );

  Widget _content(SiteMapModel data) {
    final controller = widget.controller;
    final camera = SiteCamera.of(data.mine);
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: camera.center,
            initialZoom: camera.zoom,
            initialCameraFit: camera.fit,
            minZoom: 4,
            maxZoom: 18,
          ),
          children: [
            if (widget.tileUrl.isNotEmpty)
              TileLayer(
                urlTemplate: widget.tileUrl,
                userAgentPackageName: 'vn.dezon.buildmap',
              ),
            if (controller.place case final place?)
              SiteSearchCircle(place: place, radius: controller.radius),
            SiteMarkers(
              data: data,
              showMine: controller.showMine,
              showRecent: controller.showRecent,
              showStale: controller.showStale,
              me: controller.me,
              onOpen: (site) => unawaited(_onOpen(site)),
              onOpenOther: widget.guest
                  ? (id) => unawaited(
                      Navigator.pushNamed(context, AppRoutes.publicSite(id)),
                    )
                  : null,
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          top: AppSpace.s3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              if (!widget.guest)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
                  child: SiteSearchPanel(
                    controller: controller,
                    query: _query,
                    onFind: (q) => unawaited(_onFind(q)),
                    onPick: _onPick,
                    onRadius: _onRadius,
                  ),
                ),
              SiteFilterBar(controller: controller, dupDays: data.dupDays),
              if (controller.error.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
                  child: AppAlert(controller.error, tone: AppStatusTone.bad),
                ),
            ],
          ),
        ),
        Positioned(
          right: AppSpace.s3,
          bottom: AppSpace.s8,
          child: AppMapRoundButton(
            icon: AppIcons.myLocation,
            label: 'Về vị trí của tôi',
            onPressed: _onLocate,
          ),
        ),
        const Positioned(
          right: 0,
          bottom: 0,
          child: AppMapAttribution(Env.mapAttribution),
        ),
      ],
    );
  }
}
