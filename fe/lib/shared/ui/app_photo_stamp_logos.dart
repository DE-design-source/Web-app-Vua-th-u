import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Logo in trên ảnh, giải mã một lần rồi dùng lại cho các lần chụp sau (không huỷ).
abstract final class AppStampLogos {
  static Future<ui.Image?>? _vuaThau;
  static Uint8List? _brandBytes;
  static Future<ui.Image?>? _brand;

  static Future<ui.Image?> vuaThau() => _vuaThau ??= _loadLogo();

  static Future<ui.Image?> brand(Uint8List? bytes) {
    if (_brand == null || !identical(bytes, _brandBytes)) {
      _brandBytes = bytes;
      _brand = _decodeLogo(bytes);
    }
    return _brand ?? Future.value();
  }
}

Future<ui.Image?> _loadLogo() async {
  try {
    final bytes = await rootBundle.load('assets/images/logo_vuathau.png');
    final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  } on Exception {
    return null;
  }
}

/// Logo công ty hỏng hoặc không đọc được: in tên dạng chữ.
Future<ui.Image?> _decodeLogo(Uint8List? bytes) async {
  if (bytes == null || bytes.isEmpty) return null;
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    return (await codec.getNextFrame()).image;
  } on Exception {
    return null;
  }
}
