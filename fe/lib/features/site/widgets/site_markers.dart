import 'dart:math' as math;

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_camera.dart';
import 'package:buildmap/features/site/site_cluster.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_map_pin.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

enum _Kind { mine, recent, stale }

typedef _Pin = ({double lat, double lng, _Kind kind, MySiteModel? site});

/// Ghim công trình trên bản đồ, gom thành cụm có số khi thu nhỏ; bấm cụm để phóng vào.
/// Đặt trong `FlutterMap.children` (đọc mức phóng hiện tại).
class SiteMarkers extends StatelessWidget {
  const SiteMarkers({
    super.key,
    required this.data,
    required this.showMine,
    required this.showRecent,
    required this.showStale,
    required this.onOpen,
    this.me,
  });

  final SiteMapModel data;
  final bool showMine;
  final bool showRecent;
  final bool showStale;
  final ValueChanged<MySiteModel> onOpen;
  final DevicePosition? me;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final camera = MapCamera.of(context);
    final pins = <_Pin>[
      for (final s in data.others)
        if (s.recent ? showRecent : showStale)
          (
            lat: s.lat,
            lng: s.lng,
            kind: s.recent ? _Kind.recent : _Kind.stale,
            site: null,
          ),
      if (showMine)
        for (final s in data.mine)
          (lat: s.lat, lng: s.lng, kind: _Kind.mine, site: s),
    ];
    Color color(_Kind kind) => switch (kind) {
      _Kind.mine => c.pinMine,
      _Kind.recent => c.pinRecent,
      _Kind.stale => c.pinStale,
    };
    final clusters = clusterSites(
      pins,
      (p) => LatLng(p.lat, p.lng),
      camera.zoom,
    );
    // Cụm vẽ sau ghim lẻ; ghim của tôi vẽ sau cùng để không bị che.
    clusters.sort((a, b) => _rank(a).compareTo(_rank(b)));
    final me = this.me;
    return MarkerLayer(
      markers: [
        for (final cluster in clusters)
          if (cluster.isSingle)
            _pin(cluster.items.single, color(cluster.items.single.kind))
          else
            _cluster(context, cluster, color(_top(cluster))),
        if (me != null)
          Marker(
            point: LatLng(me.lat, me.lng),
            child: Icon(
              AppIcons.myLocation,
              color: c.primary,
              semanticLabel: 'Vị trí của tôi',
            ),
          ),
      ],
    );
  }

  Marker _pin(_Pin pin, Color color) {
    final site = pin.site;
    return Marker(
      point: LatLng(pin.lat, pin.lng),
      width: AppSize.control,
      height: AppSize.control,
      alignment: Alignment.topCenter,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AppMapPin(
          color: color,
          label: switch (pin.kind) {
            _Kind.mine => 'Công trình của tôi: ${site?.address ?? ''}',
            _Kind.recent => 'Công trình đã có người chụp',
            _Kind.stale => 'Công trình chụp lại được',
          },
          onTap: site == null ? null : () => onOpen(site),
        ),
      ),
    );
  }

  Marker _cluster(BuildContext context, SiteCluster<_Pin> cluster, Color c) {
    final size = AppMapCluster.diameter(cluster.items.length);
    return Marker(
      point: cluster.center,
      width: size,
      height: size,
      child: AppMapCluster(
        count: cluster.items.length,
        color: c,
        onTap: () => _zoomInto(context, cluster),
      ),
    );
  }

  static void _zoomInto(BuildContext context, SiteCluster<_Pin> cluster) {
    final map = MapController.of(context);
    final camera = MapCamera.of(context);
    final points = [for (final p in cluster.items) LatLng(p.lat, p.lng)];
    final bounds = LatLngBounds.fromPoints(points);
    final fit = CameraFit.bounds(
      bounds: bounds,
      padding: SiteCamera.fitPadding,
      maxZoom: 17,
    ).fit(camera);
    // Vừa khung mà không gần hơn (cụm trải rộng, hoặc mọi ghim trùng một chỗ): phóng thêm 2 mức về tâm cụm
    if (fit.zoom < camera.zoom + 1) {
      map.move(cluster.center, math.min(camera.zoom + 2, 17));
      return;
    }
    map.move(fit.center, fit.zoom);
  }

  static _Kind _top(SiteCluster<_Pin> cluster) {
    final kinds = {for (final p in cluster.items) p.kind};
    return kinds.contains(_Kind.mine)
        ? _Kind.mine
        : kinds.contains(_Kind.recent)
        ? _Kind.recent
        : _Kind.stale;
  }

  static int _rank(SiteCluster<_Pin> cluster) =>
      cluster.isSingle ? (cluster.items.single.kind == _Kind.mine ? 2 : 0) : 1;
}
