import 'dart:async';

import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_pin_controller.dart';
import 'package:buildmap/features/contractor/contractor_repository.dart';
import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Ghim vị trí công trình (app cũ: PinPage). Trả LatLng đã chọn, null nếu thoát.
class ContractorPinPage extends StatefulWidget {
  const ContractorPinPage({
    super.key,
    required this.repo,
    this.initial,
    this.query = '',
    this.location = const DeviceLocationService(),
    this.tileUrl = Env.mapTileUrl,
  });

  final ContractorRepository repo;

  /// Vị trí đã ghim; không có thì tìm theo [query] (địa chỉ đang nhập).
  final LatLng? initial;
  final String query;
  final LocationService location;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  @override
  State<ContractorPinPage> createState() => _ContractorPinPageState();
}

class _ContractorPinPageState extends State<ContractorPinPage> {
  static const double _closeZoom = 17;

  final MapController _map = MapController();
  late final TextEditingController _query = TextEditingController(
    text: widget.query,
  );
  late final ContractorPinController _controller = ContractorPinController(
    widget.repo,
    widget.location,
    initial: widget.initial,
  );
  bool _ready = false;
  LatLng? _pending;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _controller.dispose();
    _map.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final found = await _controller.start(widget.query);
    if (found != null && mounted) _moveTo(found, _closeZoom);
  }

  void _moveTo(LatLng point, double zoom) {
    if (_ready) {
      _map.move(point, zoom);
    } else {
      _pending = point;
    }
  }

  void _onMapReady() {
    _ready = true;
    final pending = _pending;
    if (pending != null) _map.move(pending, _closeZoom);
  }

  Future<void> _onSearch(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final (:point, :stale) = await _controller.search(query);
    if (!mounted || stale) return;
    if (point == null) {
      showAppSnackBar(
        context,
        'Không tìm thấy địa chỉ này. Kéo bản đồ để ghim tay.',
      );
      return;
    }
    _moveTo(point, _closeZoom);
  }

  Future<void> _onLocate() async {
    final (:point, :message) = await _controller.locate();
    if (!mounted) return;
    if (message.isNotEmpty) showAppSnackBar(context, message);
    if (point != null) _moveTo(point, 18);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final address = _controller.address;
      return AppPage(
        title: 'Ghim vị trí công trình',
        subtitle: 'Kéo bản đồ cho mũi ghim chỉ đúng công trình',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s3,
              children: [
                const AppIconBox(AppIcons.place),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppText(
                        'Vị trí công trình',
                        size: AppTextSize.caption,
                        tone: AppTone.muted,
                      ),
                      AppText(
                        address.isNotEmpty
                            ? address
                            : 'Kéo bản đồ để mũi ghim chỉ đúng công trình.',
                        strong: true,
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AppButton(
              label: 'Dùng vị trí này',
              icon: AppIcons.done,
              onPressed: _controller.hasPicked
                  ? () => Navigator.pop(context, _controller.center)
                  : null,
            ),
          ],
        ),
        body: Stack(
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: _controller.center,
                initialZoom: _controller.hasStart ? _closeZoom : 5.5,
                minZoom: 4,
                maxZoom: 19,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onMapReady: _onMapReady,
                onPositionChanged: (camera, hasGesture) =>
                    _controller.moved(camera.center, byUser: hasGesture),
              ),
              children: [
                if (widget.tileUrl.isNotEmpty)
                  TileLayer(
                    urlTemplate: widget.tileUrl,
                    userAgentPackageName: 'vn.dezon.buildmap',
                    maxNativeZoom: 19,
                  ),
              ],
            ),
            const _CenterPin(),
            Positioned(
              left: AppSpace.s3,
              right: AppSpace.s3,
              top: AppSpace.s3,
              child: AppMapSearchBar(
                controller: _query,
                hint: 'Tìm địa chỉ công trình...',
                onSearch: _onSearch,
              ),
            ),
            Positioned(
              right: AppSpace.s3,
              top: AppSize.header + AppSpace.s6,
              child: AppMapRoundButton(
                icon: AppIcons.myLocation,
                label: 'Vị trí của tôi',
                onPressed: _onLocate,
              ),
            ),
            const Positioned(
              right: 0,
              bottom: 0,
              child: AppMapAttribution(Env.mapAttribution),
            ),
          ],
        ),
      );
    },
  );
}

/// Ghim cố định giữa bản đồ, mũi ghim chạm đúng tâm.
class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSize.iconLg),
        child: Icon(
          AppIcons.location,
          size: AppSize.iconLg,
          color: AppColors.of(context).danger,
          semanticLabel: 'Mũi ghim',
        ),
      ),
    ),
  );
}
