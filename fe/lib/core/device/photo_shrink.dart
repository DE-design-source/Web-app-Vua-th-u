import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:buildmap/core/device/jpeg_codec.dart';
import 'package:buildmap/core/utils/jpeg_encoder.dart';
import 'package:flutter/foundation.dart';

/// Thu nhỏ ảnh chọn từ máy (cạnh dài tối đa [maxSide]) và nén JPEG; ảnh không đọc được thì trả nguyên ảnh.
/// Dùng cho web: trình duyệt thu nhỏ sẵn thì mất EXIF (toạ độ), nên app đọc ảnh gốc rồi tự thu nhỏ.
Future<Uint8List> shrinkPhoto(
  Uint8List source, {
  int maxSide = 1920,
  int quality = 85,
}) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(source);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        final scale = math.min(1.0, maxSide / math.max(w, h));
        return ui.TargetImageSize(
          width: (w * scale).round(),
          height: (h * scale).round(),
        );
      },
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    try {
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (raw == null) return source;
      final pixels = raw.buffer.asUint8List(
        raw.offsetInBytes,
        raw.lengthInBytes,
      );
      final w = image.width;
      final h = image.height;
      return await platformJpeg(pixels, w, h, quality) ??
          await compute(_jpeg, (pixels, w, h, quality));
    } finally {
      image.dispose();
    }
  } on Exception {
    return source;
  }
}

Uint8List _jpeg((Uint8List, int, int, int) image) =>
    encodeJpeg(image.$1, image.$2, image.$3, quality: image.$4);
