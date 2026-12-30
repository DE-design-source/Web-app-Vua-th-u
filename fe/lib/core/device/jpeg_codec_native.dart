import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('vn.dezon.buildmap/jpeg');

/// Nén ảnh RGBA thành JPEG bằng bộ nén của máy (Android, iOS) ở luồng riêng;
/// null khi máy không có (máy tính, test) hoặc nén lỗi: nơi gọi tự nén bằng Dart.
Future<Uint8List?> platformJpeg(
  Uint8List rgba,
  int width,
  int height,
  int quality,
) async {
  try {
    return await _channel.invokeMethod<Uint8List>('encode', {
      'rgba': rgba,
      'width': width,
      'height': height,
      'quality': quality,
    });
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
