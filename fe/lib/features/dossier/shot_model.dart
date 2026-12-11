import 'dart:typed_data';

import 'package:buildmap/core/device/location_service.dart';
import 'package:buildmap/core/session/api_mapping.dart';

/// Ảnh chờ tải lên. Ảnh chọn từ máy không có [takenAt], [position]: máy chủ đọc EXIF.
class ShotModel {
  const ShotModel({
    required this.name,
    required this.bytes,
    this.takenAt,
    this.position,
    this.address = '',
    this.fingerprint,
  });

  final String name;
  final Uint8List bytes;
  final DateTime? takenAt;
  final DevicePosition? position;

  /// Địa chỉ in trên ảnh (máy chủ đổi từ toạ độ lúc chụp); rỗng khi chưa có.
  final String address;

  /// dHash của ảnh chụp trong app để chặn chụp lặp; null với ảnh chọn từ máy hoặc khi không tính được.
  final Uint8List? fingerprint;

  /// Bản sao có địa chỉ [value] (khách vừa đăng nhập mới lấy được địa chỉ).
  ShotModel withAddress(String value) => ShotModel(
    name: name,
    bytes: bytes,
    takenAt: takenAt,
    position: position,
    address: value,
    fingerprint: fingerprint,
  );

  /// Một phần tử của trường `meta` khi tải ảnh: {t, lat, lng, addr}, t là giờ Việt Nam.
  Map<String, Object?> metaJson() {
    final p = position;
    final t = takenAt;
    return {
      if (t != null) 't': formatVietnamMinute(t),
      if (p != null) ...{'lat': p.lat, 'lng': p.lng},
      if (address.isNotEmpty) 'addr': address,
    };
  }
}
