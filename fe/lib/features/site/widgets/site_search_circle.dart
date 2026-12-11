import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/site/site_search_model.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Vòng bán kính quanh địa điểm vừa tìm.
class SiteSearchCircle extends StatelessWidget {
  const SiteSearchCircle({
    super.key,
    required this.place,
    required this.radius,
  });

  final SitePlaceModel place;

  /// Mét.
  final int radius;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return CircleLayer(
      circles: [
        CircleMarker(
          point: LatLng(place.lat, place.lng),
          radius: radius.toDouble(),
          useRadiusInMeter: true,
          color: c.pinMine.withValues(alpha: 0.07),
          borderColor: c.pinMine,
          borderStrokeWidth: 2,
        ),
      ],
    );
  }
}
