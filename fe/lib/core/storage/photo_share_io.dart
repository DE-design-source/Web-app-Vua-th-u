import 'package:buildmap/core/storage/photo_share.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// App Android, iOS: ảnh đã tự lưu vào thư viện ảnh khi chụp, không cần nút lưu qua bảng chia sẻ.
class DevicePhotoShare implements PhotoShare {
  const DevicePhotoShare();

  @override
  bool get isSupported => false;

  @override
  Future<String> share(
    List<({String name, Uint8List bytes})> photos, {
    Rect? origin,
  }) async => '';
}

/// Nút "Chia sẻ" của nhà thầu: mở bảng chia sẻ của hệ thống (Zalo, Messenger...) với ảnh vừa chụp.
class SystemPhotoShare implements PhotoShare {
  const SystemPhotoShare();

  @override
  bool get isSupported => true;

  @override
  Future<String> share(
    List<({String name, Uint8List bytes})> photos, {
    Rect? origin,
  }) async {
    if (photos.isEmpty) return '';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            for (final p in photos)
              XFile.fromData(p.bytes, name: p.name, mimeType: 'image/jpeg'),
          ],
          fileNameOverrides: [for (final p in photos) p.name],
          sharePositionOrigin: origin,
        ),
      );
      return '';
    } on PlatformException {
      return 'Chưa mở được bảng chia sẻ, bấm lại nút nhé.';
    }
  }
}
