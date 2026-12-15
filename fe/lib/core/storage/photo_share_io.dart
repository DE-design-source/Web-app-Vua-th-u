import 'dart:typed_data';

import 'package:buildmap/core/storage/photo_share.dart';

/// App Android, iOS: ảnh đã tự lưu vào thư viện ảnh khi chụp, không cần chia sẻ.
class DevicePhotoShare implements PhotoShare {
  const DevicePhotoShare();

  @override
  bool get isSupported => false;

  @override
  Future<String> share(List<({String name, Uint8List bytes})> photos) async =>
      '';
}
