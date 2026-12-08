import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Một ghim, hoặc một cụm ghim nằm gần nhau ở mức phóng hiện tại.
final class SiteCluster<T> {
  const SiteCluster(this.items, this.center);

  final List<T> items;

  /// Tâm cụm: trung bình toạ độ các ghim.
  final LatLng center;

  bool get isSingle => items.length == 1;
}

/// Gom các ghim cách nhau dưới [radius] điểm ảnh ở mức phóng [zoom] (Web Mercator, ô 256),
/// rồi gộp tiếp các cụm còn sát nhau để vòng số không che nhau.
///
/// Chỉ phụ thuộc mức phóng nguyên: lia bản đồ không đổi cụm.
/// Từ [maxZoom] trở lên không gom: thấy từng công trình.
List<SiteCluster<T>> clusterSites<T>(
  List<T> items,
  LatLng Function(T item) at,
  double zoom, {
  double radius = 56,
  double maxZoom = 16,
}) {
  if (zoom >= maxZoom) {
    return [
      for (final item in items) SiteCluster([item], at(item)),
    ];
  }
  final scale = 256 * math.pow(2, zoom.floor()).toDouble();
  final groups = <_Group<T>>[];
  for (final item in items) {
    final (x, y) = _pixel(at(item), scale);
    _Group<T>? near;
    var best = radius;
    for (final g in groups) {
      final d = g.distance(x, y);
      if (d < best) (near, best) = (g, d);
    }
    (near ?? (groups..add(_Group<T>())).last).add(item, x, y);
  }
  // Tâm cụm dịch khi thêm ghim: gộp các cụm còn sát nhau tới khi hết
  for (var merged = true; merged;) {
    merged = false;
    for (var i = 0; i < groups.length && !merged; i++) {
      for (var j = i + 1; j < groups.length; j++) {
        if (groups[i].distance(groups[j].x, groups[j].y) < radius) {
          groups[i].absorb(groups.removeAt(j));
          merged = true;
          break;
        }
      }
    }
  }
  return [
    for (final g in groups) SiteCluster(g.items, _center(g.items.map(at))),
  ];
}

final class _Group<T> {
  final List<T> items = [];
  double _sx = 0;
  double _sy = 0;

  double get x => _sx / items.length;
  double get y => _sy / items.length;

  double distance(double px, double py) =>
      math.sqrt((x - px) * (x - px) + (y - py) * (y - py));

  void add(T item, double px, double py) {
    items.add(item);
    _sx += px;
    _sy += py;
  }

  void absorb(_Group<T> other) {
    items.addAll(other.items);
    _sx += other._sx;
    _sy += other._sy;
  }
}

(double, double) _pixel(LatLng p, double scale) {
  final s = math.sin(p.latitude * math.pi / 180).clamp(-0.9999, 0.9999);
  return (
    (p.longitude + 180) / 360 * scale,
    (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * scale,
  );
}

LatLng _center(Iterable<LatLng> points) {
  var lat = 0.0;
  var lng = 0.0;
  var n = 0;
  for (final p in points) {
    lat += p.latitude;
    lng += p.longitude;
    n++;
  }
  return LatLng(lat / n, lng / n);
}
