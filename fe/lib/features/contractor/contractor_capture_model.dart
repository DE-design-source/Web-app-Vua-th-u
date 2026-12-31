import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/utils/company_name.dart';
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

/// Tên in trên ảnh: thương hiệu, tên công ty (cách hiển thị chuẩn), họ tên. Bỏ giá trị chỉ là số điện thoại
/// (tài khoản cá nhân bấm "Để sau" từng lấy SĐT làm tên); không có tên thì ảnh không in tên.
String ntStampBrandName(String brand, String company, String userName) => [
  brand.trim(),
  displayCompanyName(company),
  userName.trim(),
].firstWhere((s) => s.isNotEmpty && !ntIsPhoneLike(s), orElse: () => '');

/// Chuỗi chỉ gồm số (có thể kèm +, khoảng trắng, dấu chấm): là SĐT, không phải tên.
bool ntIsPhoneLike(String value) =>
    RegExp(r'^\+?[\d .]{8,}$').hasMatch(value.trim());

/// Lý do chưa tải được nhật ký; rỗng khi gửi được.
String ntUploadProblem({required bool hasMedia, required bool hasTarget}) {
  if (!hasMedia) {
    return 'Chụp ít nhất 1 ảnh cho nhật ký hôm nay.';
  }
  return hasTarget ? '' : 'Chọn dự án cho nhật ký này rồi bấm Tải lên.';
}

/// Câu báo khi tải lỗi: ảnh vẫn giữ để thử lại.
String ntUploadRetryText(String message) =>
    '$message Ảnh vẫn còn đây, bấm Tải lên để thử lại.';

/// Ảnh nhật ký đã in chữ, kèm giờ chụp (UTC), vị trí và địa chỉ lúc chụp.
class NtShot {
  const NtShot({
    required this.name,
    required this.bytes,
    required this.takenAt,
    this.lat,
    this.lng,
    this.address = '',
    this.saved = false,
  });

  final String name;
  final Uint8List bytes;
  final DateTime takenAt;
  final double? lat;
  final double? lng;
  final String address;

  /// Đã lưu vào thư viện ảnh của máy ("Lưu ảnh vào máy"); ghi cùng ảnh chờ để mở lại app không lưu lặp.
  final bool saved;

  NtShot markSaved() => NtShot(
    name: name,
    bytes: bytes,
    takenAt: takenAt,
    lat: lat,
    lng: lng,
    address: address,
    saved: true,
  );
}

/// Giờ, vị trí theo ảnh đầu tiên; chưa có ảnh thì lấy lúc tải và vị trí hiện tại.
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

/// Chỗ chụp: toạ độ ảnh đầu tiên, chưa có thì vị trí hiện tại.
({double? lat, double? lng}) ntShotPlace(
  List<NtShot> shots,
  DevicePosition? position,
) {
  final first = shots.isEmpty ? null : shots.first;
  return (lat: first?.lat ?? position?.lat, lng: first?.lng ?? position?.lng);
}

/// Khoảng cách (m) từ chỗ chụp ảnh đầu tiên (hoặc vị trí hiện tại) tới dự án; null khi thiếu toạ độ.
double? ntDistance(
  NtProject? project,
  List<NtShot> shots,
  DevicePosition? position,
) {
  final (:lat, :lng) = ntShotPlace(shots, position);
  return _metersTo(project, lat, lng);
}

double? _metersTo(NtProject? project, double? lat, double? lng) {
  final la = project?.lat;
  final ln = project?.lng;
  if (la == null || ln == null || lat == null || lng == null) return null;
  return distanceMeters(lat, lng, la, ln);
}

/// Địa chỉ chỗ chụp: của ảnh đầu tiên (ảnh chọn từ máy có toạ độ riêng), chưa có thì địa chỉ hiện tại.
String ntShotAddress(List<NtShot> shots, String current) {
  final first = shots.isEmpty ? '' : shots.first.address.trim();
  return first.isNotEmpty ? first : current;
}

/// Chụp cách dự án trong chừng này mét thì tính là trùng địa điểm (góp ý 31/12/2026).
const double ntMatchMeters = 200;

/// Dự án gần chỗ chụp nhất trong [ntMatchMeters]; null khi không có hoặc thiếu toạ độ.
NtProject? ntNearestProject(
  List<NtProject> projects,
  double? lat,
  double? lng,
) {
  NtProject? best;
  var bestMeters = ntMatchMeters;
  for (final p in projects) {
    final d = _metersTo(p, lat, lng);
    if (d != null && d <= bestMeters) {
      best = p;
      bestMeters = d;
    }
  }
  return best;
}

/// Tên dự án tạo tự động: đoạn đầu của địa chỉ chỗ chụp (số nhà, đường); không có địa chỉ thì theo ngày chụp.
String ntNewProjectName(String address, DateTime takenAt) {
  final head = address.split(',').first.trim();
  return head.isNotEmpty ? head : 'Dự án ${formatDate(takenAt)}';
}
