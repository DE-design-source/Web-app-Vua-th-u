import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:buildmap/core/storage/web_download.dart';
import 'package:gal/gal.dart';

/// Lưu ảnh vào thư viện ảnh không được; [message] là lý do bằng tiếng Việt.
class GallerySaveException implements Exception {
  const GallerySaveException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Lưu ảnh vào thư viện ảnh của máy (album Vua Thầu); web trên Android: tải ảnh về thư mục Download.
abstract interface class GallerySaver {
  /// false trên web, trừ Chrome trên Android (tự tải ảnh về máy, 22/12/2026).
  bool get isSupported;

  /// Ném [GallerySaveException] khi chưa được phép hoặc lưu lỗi.
  Future<void> saveImage(Uint8List bytes, {required String name});
}

class DeviceGallerySaver implements GallerySaver {
  const DeviceGallerySaver();

  static const String album = 'Vua Thầu';

  @override
  bool get isSupported => !kIsWeb || canAutoDownload;

  @override
  Future<void> saveImage(Uint8List bytes, {required String name}) async {
    if (!isSupported) return;
    if (kIsWeb) {
      try {
        await downloadImage(bytes, name);
      } on Object {
        throw const GallerySaveException('trình duyệt không tải được ảnh.');
      }
      return;
    }
    try {
      if (!await Gal.hasPermission(toAlbum: true) &&
          !await Gal.requestPermission(toAlbum: true)) {
        throw const GallerySaveException(
          'chưa cho phép app lưu ảnh vào thư viện ảnh.',
        );
      }
      await Gal.putImageBytes(bytes, album: album, name: name);
    } on GalException catch (e) {
      throw GallerySaveException(_reason(e.type));
    } on PlatformException {
      throw const GallerySaveException('máy không lưu được ảnh.');
    }
  }

  static String _reason(GalExceptionType type) => switch (type) {
    GalExceptionType.permissionDenied =>
      'chưa cho phép app lưu ảnh vào thư viện ảnh.',
    GalExceptionType.notEnoughSpace => 'máy hết dung lượng.',
    GalExceptionType.notSupportedFormat => 'máy không hỗ trợ định dạng ảnh.',
    GalExceptionType.unexpected => 'máy không lưu được ảnh.',
  };
}
