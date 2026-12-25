import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/appraisal/appraisal_project_model.dart';
import 'package:buildmap/features/appraisal/widgets/nearby_markers.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Bản đồ quét quanh tôi: chấm vị trí, vòng bán kính nét đứt (mét thật), ghim đánh số 1..N.
/// Đổi vị trí hoặc bán kính thì bản đồ vừa khung vòng quét.
class NearbyMap extends StatefulWidget {
  const NearbyMap({
    super.key,
    required this.position,
    required this.radius,
    required this.radiusLabel,
    required this.items,
    required this.selectedId,
    required this.onSelect,
    required this.tileUrl,
    this.bottomInset = 0,
  });

  final DevicePosition? position;

  /// Mét.
  final int radius;
  final String radiusLabel;

  /// Theo thứ tự danh sách (gần nhất trước); số trên ghim là vị trí trong danh sách.
  final List<AppraisalProjectModel> items;
  final int? selectedId;
  final ValueChanged<int?> onSelect;

  /// Rỗng thì không tải ô bản đồ (dùng trong test).
  final String tileUrl;

  /// Phần dưới bản đồ bị bảng che: chừa ra khi vừa khung.
  final double bottomInset;

  @override
  State<NearbyMap> createState() => _NearbyMapState();
}

class _NearbyMapState extends State<NearbyMap> {
  static const LatLng _fallback = LatLng(10.78, 106.70);
  static const Distance _distance = Distance();

  final MapController _map = MapController();
  bool _ready = false;

  LatLng? get _center => switch (widget.position) {
    final p? => LatLng(p.lat, p.lng),
    null => null,
  };

  /// Các điểm trên vòng tròn bán kính [radius] mét quanh [center] (vẽ nét đứt, vừa khung).
  static List<LatLng> _ring(LatLng center, int radius) => [
    for (var deg = 0; deg <= 360; deg += 6)
      _distance.offset(center, radius, deg),
  ];

  CameraFit _fit(LatLng center) => CameraFit.coordinates(
    coordinates: _ring(center, widget.radius),
    padding: EdgeInsets.fromLTRB(
      AppSpace.s6,
      AppSpace.s12 + AppSpace.s6,
      AppSpace.s6,
      widget.bottomInset + AppSpace.s4,
    ),
  );

  void _fitNow() {
    final center = _center;
    if (_ready && center != null) _map.fitCamera(_fit(center));
  }

  @override
  void didUpdateWidget(NearbyMap old) {
    super.didUpdateWidget(old);
    final moved =
        old.position?.lat != widget.position?.lat ||
        old.position?.lng != widget.position?.lng;
    if (moved || old.radius != widget.radius) _fitNow();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final center = _center;
    final ring = center == null
        ? const <LatLng>[]
        : _ring(center, widget.radius);
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: center ?? _fallback,
        initialZoom: 11,
        initialCameraFit: center == null ? null : _fit(center),
        onMapReady: () => _ready = true,
        onTap: (_, _) => widget.onSelect(null),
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
        if (center != null) ...[
          CircleLayer(
            circles: [
              CircleMarker(
                point: center,
                radius: widget.radius.toDouble(),
                useRadiusInMeter: true,
                color: c.pinMine.withValues(alpha: 0.08),
              ),
            ],
          ),
          PolylineLayer(
            polylines: [
              Polyline(
                points: ring,
                color: c.pinMine,
                strokeWidth: 2,
                pattern: StrokePattern.dashed(
                  segments: const [AppSpace.s2, AppSpace.s2],
                ),
              ),
            ],
          ),
        ],
        MarkerLayer(
          markers: [
            // Ghim đang chọn vẽ sau cùng để nằm trên các ghim khác.
            for (final selected in [false, true])
              for (final (i, p) in widget.items.indexed)
                if ((p.id == widget.selectedId) == selected)
                  if ((p.lat, p.lng) case (final lat?, final lng?))
                    Marker(
                      point: LatLng(lat, lng),
                      width: AppSize.control,
                      height: AppSize.control,
                      child: NearbyPin(
                        number: i + 1,
                        selected: selected,
                        label: 'Công trình ${i + 1}: ${p.address}',
                        onTap: () => widget.onSelect(p.id),
                      ),
                    ),
            if (center != null) ...[
              Marker(
                point: _distance.offset(center, widget.radius, 0),
                width: AppSize.thumb,
                height: AppSize.header,
                child: NearbyRadiusLabel(widget.radiusLabel),
              ),
              Marker(
                point: center,
                width: NearbyUserDot.size,
                height: NearbyUserDot.size,
                child: const NearbyUserDot(),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
