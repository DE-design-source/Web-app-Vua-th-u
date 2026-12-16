import 'dart:typed_data';

import 'package:buildmap/core/device/capture_location.dart';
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

  ShotModel _withAddress(String value) => ShotModel(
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

/// Điền địa chỉ cho ảnh đã có toạ độ mà chưa có địa chỉ: ảnh chụp gần [here] dùng địa chỉ
/// của [here], chụp nơi khác thì hỏi [addressOf] theo toạ độ của ảnh.
Future<List<ShotModel>> fillShotAddresses(
  List<ShotModel> shots,
  CapturePlace here,
  Future<String> Function(DevicePosition position) addressOf,
) async {
  final known = <(DevicePosition, String)>[
    if (here.position case final p?) (p, here.address),
  ];
  final filled = <ShotModel>[];
  for (final shot in shots) {
    final p = shot.position;
    if (p == null || shot.address.isNotEmpty) {
      filled.add(shot);
      continue;
    }
    var at = known.indexWhere(
      (k) =>
          CaptureLocation.metersBetween(k.$1, p) <= CaptureLocation.movedMeters,
    );
    if (at < 0) {
      known.add((p, await addressOf(p)));
      at = known.length - 1;
    }
    final address = known[at].$2;
    filled.add(address.isEmpty ? shot : shot._withAddress(address));
  }
  return filled;
}

/// [current] sau khi đã điền địa chỉ: ảnh nào có trong [before] thì lấy bản tương ứng của
/// [filled] (cùng chỗ), ảnh chụp thêm hoặc đã bỏ trong lúc chờ giữ đúng như [current].
List<ShotModel> replaceShots(
  List<ShotModel> current,
  List<ShotModel> before,
  List<ShotModel> filled,
) {
  final next = Map<ShotModel, ShotModel>.identity();
  for (var i = 0; i < before.length && i < filled.length; i++) {
    next[before[i]] = filled[i];
  }
  return [for (final s in current) next[s] ?? s];
}
