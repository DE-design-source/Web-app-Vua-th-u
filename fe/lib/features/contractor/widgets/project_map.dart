import 'package:buildmap/core/config/env.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_map_controls.dart';
import 'package:buildmap/shared/ui/app_map_pin.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Bản đồ dự án của tôi: ghim kèm tên, bấm để mở chi tiết.
class ProjectMap extends StatefulWidget {
  const ProjectMap({
    super.key,
    required this.projects,
    required this.tileUrl,
    required this.onOpen,
  });

  /// Chỉ dự án đã có toạ độ.
  final List<NtProject> projects;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;
  final ValueChanged<NtProject> onOpen;

  @override
  State<ProjectMap> createState() => _ProjectMapState();
}

class _ProjectMapState extends State<ProjectMap> {
  static const LatLng _fallback = LatLng(10.78, 106.70);

  final MapController _map = MapController();
  bool _ready = false;

  List<LatLng> get _points => _pointsOf(widget.projects);

  static List<LatLng> _pointsOf(List<NtProject> projects) => [
    for (final p in projects) LatLng(p.lat ?? 0, p.lng ?? 0),
  ];

  /// Vừa khung mọi ghim (tên dự án nằm phía trên ghim); một ghim thì xem gần.
  static CameraFit _fit(List<LatLng> points) => CameraFit.coordinates(
    coordinates: points,
    maxZoom: 13,
    padding: const EdgeInsets.fromLTRB(
      AppSize.thumb,
      AppSize.thumb,
      AppSize.thumb,
      AppSize.header,
    ),
  );

  /// Có thêm, bớt, đổi điểm thì xem lại đủ các ghim; tải lại như cũ thì giữ chỗ đang xem.
  @override
  void didUpdateWidget(ProjectMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final points = _points;
    if (!_ready || points.isEmpty) return;
    if (listEquals(points, _pointsOf(oldWidget.projects))) return;
    _map.fitCamera(_fit(points));
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = widget.projects;
    final points = _points;
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _fallback,
            initialZoom: 11,
            initialCameraFit: points.isEmpty ? null : _fit(points),
            onMapReady: () => _ready = true,
            minZoom: 4,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            if (widget.tileUrl.isNotEmpty)
              TileLayer(
                urlTemplate: widget.tileUrl,
                userAgentPackageName: 'vn.dezon.buildmap',
              ),
            MarkerLayer(
              markers: [
                for (final (i, p) in projects.indexed)
                  Marker(
                    point: points[i],
                    width: AppSize.thumb * 2,
                    height: AppSize.header + AppSpace.s5,
                    alignment: Alignment.topCenter,
                    child: _Pin(project: p, onTap: () => widget.onOpen(p)),
                  ),
              ],
            ),
          ],
        ),
        if (projects.isEmpty)
          const Positioned(
            left: AppSpace.s4,
            right: AppSpace.s4,
            top: AppSpace.s3,
            child: AppAlert(
              'Dự án hiện trên bản đồ sau lần chụp nhật ký đầu tiên (lấy vị trí GPS).',
              tone: AppStatusTone.draft,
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

class _Pin extends StatelessWidget {
  const _Pin({required this.project, required this.onTap});

  final NtProject project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: 'Mở dự án ${project.name}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: c.brand,
              shape: const StadiumBorder(),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                child: AppText(
                  project.name,
                  size: AppTextSize.caption,
                  tone: AppTone.onBrand,
                  strong: true,
                  maxLines: 1,
                ),
              ),
            ),
            AppMapPin(color: c.pinMine),
          ],
        ),
      ),
    );
  }
}
