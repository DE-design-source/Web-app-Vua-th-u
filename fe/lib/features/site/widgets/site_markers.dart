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

typedef _Pin = ({
  double lat,
  double lng,
  _Kind kind,
  MySiteModel? site,
  int? otherId,
});

/// Bán kính gom cụm (điểm ảnh) khi vòng cụm đủ cỡ; co theo cỡ vòng để các vòng không che nhau.
const double _clusterRadius = 56;

/// Ghim công trình trên bản đồ, gom thành cụm có số khi thu nhỏ; bấm cụm để bay vào.
/// Ghim và cụm to nhỏ liền mạch theo mức phóng. Đặt trong `FlutterMap.children`.
class SiteMarkers extends StatefulWidget {
  const SiteMarkers({
    super.key,
    required this.data,
    required this.showMine,
    required this.showRecent,
    required this.showStale,
    required this.onOpen,
    this.onOpenOther,
    this.me,
  });

  final SiteMapModel data;
  final bool showMine;
  final bool showRecent;
  final bool showStale;
  final ValueChanged<MySiteModel> onOpen;

  /// Bấm ghim công trình công khai (có mã): mở chi tiết; null thì ghim không bấm được.
  final ValueChanged<int>? onOpenOther;
  final DevicePosition? me;

  @override
  State<SiteMarkers> createState() => _SiteMarkersState();
}

class _SiteMarkersState extends State<SiteMarkers>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: AppMotion.fast * 3,
  );

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final zoom = MapCamera.of(context).zoom;
    final pinScale = AppMapScale.pin(zoom);
    final clusterScale = AppMapScale.cluster(zoom);
    final pins = <_Pin>[
      for (final s in widget.data.others)
        if (s.recent ? widget.showRecent : widget.showStale)
          (
            lat: s.lat,
            lng: s.lng,
            kind: s.recent ? _Kind.recent : _Kind.stale,
            site: null,
            otherId: s.id,
          ),
      // chip theo ngày cũng gồm công trình của tôi (khớp số trên chip)
      for (final s in widget.data.mine)
        if (widget.showMine ||
            (s.recent ? widget.showRecent : widget.showStale))
          (lat: s.lat, lng: s.lng, kind: _Kind.mine, site: s, otherId: null),
    ];
    Color color(_Kind kind) => switch (kind) {
      _Kind.mine => c.pinMine,
      _Kind.recent => c.pinRecent,
      _Kind.stale => c.pinStale,
    };
    // Bán kính theo mức phóng nguyên: cụm không đổi khi đang chụm hai ngón giữa hai mức
    final clusters = clusterSites(
      pins,
      (p) => LatLng(p.lat, p.lng),
      zoom,
      radius: _clusterRadius * AppMapScale.cluster(zoom.floorToDouble()),
    );
    // Cụm vẽ sau ghim lẻ; ghim của tôi vẽ sau cùng để không bị che.
    clusters.sort((a, b) => _rank(a).compareTo(_rank(b)));
    final me = widget.me;
    return MarkerLayer(
      markers: [
        for (final cluster in clusters)
          if (cluster.isSingle)
            _pin(
              cluster.items.single,
              color(cluster.items.single.kind),
              pinScale,
            )
          else
            _cluster(cluster, color(_top(cluster)), clusterScale),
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

  Marker _pin(_Pin pin, Color color, double scale) {
    final site = pin.site;
    final otherId = pin.otherId;
    final onOther = widget.onOpenOther;
    final VoidCallback? onTap = site != null
        ? () => widget.onOpen(site)
        : otherId != null && onOther != null
        ? () => onOther(otherId)
        : null;
    return Marker(
      point: LatLng(pin.lat, pin.lng),
      width: AppSize.control,
      height: AppSize.control,
      alignment: Alignment.topCenter,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: AppMapPin(
          color: color,
          scale: scale,
          label: switch (pin.kind) {
            _Kind.mine => 'Công trình của tôi: ${site?.address ?? ''}',
            _Kind.recent => 'Công trình đã có người chụp',
            _Kind.stale => 'Công trình chụp lại được',
          },
          onTap: onTap,
        ),
      ),
    );
  }

  Marker _cluster(SiteCluster<_Pin> cluster, Color c, double scale) {
    final size = AppMapCluster.diameter(cluster.items.length, scale);
    return Marker(
      point: cluster.center,
      width: size,
      height: size,
      child: AppMapCluster(
        count: cluster.items.length,
        color: c,
        scale: scale,
        onTap: () => _zoomInto(cluster),
      ),
    );
  }

  void _zoomInto(SiteCluster<_Pin> cluster) {
    final camera = MapCamera.of(context);
    final points = [for (final p in cluster.items) LatLng(p.lat, p.lng)];
    final fit = CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: SiteCamera.fitPadding,
      maxZoom: 17,
    ).fit(camera);
    // Vừa khung mà không gần hơn (cụm trải rộng, hoặc mọi ghim trùng một chỗ): phóng thêm 2 mức về tâm cụm
    final (center, zoom) = fit.zoom < camera.zoom + 1
        ? (cluster.center, math.min(camera.zoom + 2, 17.0))
        : (fit.center, fit.zoom);
    _flyTo(camera, center, zoom);
  }

  /// Bay mượt từ khung hiện tại tới [center] / [zoom].
  void _flyTo(MapCamera from, LatLng center, double zoom) {
    final map = MapController.of(context);
    final lat = Tween(begin: from.center.latitude, end: center.latitude);
    final lng = Tween(begin: from.center.longitude, end: center.longitude);
    final z = Tween(begin: from.zoom, end: zoom);
    final curve = CurvedAnimation(parent: _fly, curve: Curves.easeInOutCubic);
    void step() => map.move(
      LatLng(lat.evaluate(curve), lng.evaluate(curve)),
      z.evaluate(curve),
    );
    _fly
      ..stop()
      ..reset();
    _fly.addListener(step);
    _fly.forward().whenCompleteOrCancel(() {
      _fly.removeListener(step);
      curve.dispose();
    });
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
