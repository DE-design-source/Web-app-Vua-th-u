import 'package:buildmap/core/utils/format.dart';

/// Bán kính quét quanh tôi (mét), máy chủ nhận đúng các giá trị này.
const List<int> nearbyRadii = [500, 1000, 2000, 5000];

/// Bán kính mặc định: 1 km.
const int nearbyDefaultRadius = 1000;

/// Khoảng cách, bán kính: 320 → "320 m", 1260 → "1,3 km", 2000 → "2 km" (bỏ ",0").
String formatNearbyDistance(int meters) {
  if (meters < 1000) return '$meters m';
  final tenths = (meters / 100).round();
  return tenths % 10 == 0
      ? '${tenths ~/ 10} km'
      : '${formatDecimal(tenths / 10)} km';
}
