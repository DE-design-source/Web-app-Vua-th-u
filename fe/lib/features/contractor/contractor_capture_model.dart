import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/utils/format.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/contractor_model.dart';
import 'package:flutter/foundation.dart';

/// Hạng mục chọn nhanh ở màn Xác nhận nhật ký.
const List<String> ntCaptureCategories = [
  'Cốp pha',
  'Cốt thép',
  'Đổ bê tông',
  'Xây tô',
];

/// Mô tả nhật ký = hạng mục đã chọn (theo thứ tự cố định) + ghi chú: "Cốp pha, Cốt thép. Lắp cốp pha cột tầng 2".
String ntComposeNote(Set<String> categories, String text) => [
  [
    for (final c in ntCaptureCategories)
      if (categories.contains(c)) c,
  ].join(', '),
  text.trim(),
].where((s) => s.isNotEmpty).join('. ');

/// Ảnh nhật ký đã in chữ, kèm giờ chụp (UTC), vị trí và địa chỉ lúc chụp.
class NtShot {
  const NtShot({
    required this.name,
    required this.bytes,
    required this.takenAt,
    this.lat,
    this.lng,
    this.address = '',
  });

  final String name;
  final Uint8List bytes;
  final DateTime takenAt;
  final double? lat;
  final double? lng;
  final String address;
}

/// Giờ, vị trí theo ảnh đầu tiên; chỉ có video thì lấy lúc tải và vị trí hiện tại.
/// Ảnh đầu chụp lúc chưa tra xong địa chỉ: lấy địa chỉ của ảnh sau, hoặc địa chỉ hiện tại.
NtLogMeta ntLogMeta(
  List<NtShot> shots,
  DevicePosition? position,
  String address,
) {
  final first = shots.isEmpty ? null : shots.first;
  if (first != null) {
    return NtLogMeta(
      takenAt: first.takenAt,
      lat: first.lat,
      lng: first.lng,
      address: shots
          .map((s) => s.address)
          .firstWhere((a) => a.isNotEmpty, orElse: () => address),
    );
  }
  return NtLogMeta(
    takenAt: DateTime.now().toUtc(),
    lat: position?.lat,
    lng: position?.lng,
    address: address,
  );
}

/// Cỡ logo trên ảnh: 1 nhỏ, 2 vừa, 3 lớn.
double ntBrandScale(int logoSize) => switch (logoSize) {
  1 => 0.8,
  3 => 1.25,
  _ => 1.0,
};

/// Khoảng cách (m) từ chỗ chụp ảnh đầu tiên (hoặc vị trí hiện tại) tới dự án; null khi thiếu toạ độ.
double? ntDistance(
  NtProject? project,
  List<NtShot> shots,
  DevicePosition? position,
) {
  final la = project?.lat;
  final ln = project?.lng;
  final first = shots.isEmpty ? null : shots.first;
  final lat = first?.lat ?? position?.lat;
  final lng = first?.lng ?? position?.lng;
  if (la == null || ln == null || lat == null || lng == null) return null;
  return distanceMeters(lat, lng, la, ln);
}
