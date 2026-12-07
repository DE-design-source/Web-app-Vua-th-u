import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Khung nhìn lúc mở bản đồ: vừa mọi công trình của tôi; 1 cái thì cận cảnh; không có thì cả nước.
final class SiteCamera {
  const SiteCamera._(this.center, this.zoom, [this.fit]);

  factory SiteCamera.of(List<MySiteModel> mine) {
    final points = [for (final site in mine) LatLng(site.lat, site.lng)];
    return switch (points) {
      [] => const SiteCamera._(vietnam, countryZoom),
      [final only] => SiteCamera._(only, streetZoom),
      _ => SiteCamera._(
        points.first,
        streetZoom,
        CameraFit.coordinates(
          coordinates: points,
          padding: fitPadding,
          maxZoom: streetZoom,
        ),
      ),
    };
  }

  static const LatLng vietnam = LatLng(16, 107.5);
  static const double countryZoom = 5.5;
  static const double streetZoom = 15;

  /// Chừa chỗ cho thanh tìm kiếm và chip lọc nằm đè phía trên bản đồ.
  static const EdgeInsets fitPadding = EdgeInsets.only(
    left: AppSpace.s8,
    right: AppSpace.s8,
    top: AppSpace.s12 + AppSpace.s12 + AppSpace.s12,
    bottom: AppSpace.s12,
  );

  final LatLng center;
  final double zoom;
  final CameraFit? fit;
}
