import 'dart:typed_data';

import 'package:buildmap/core/utils/exif_gps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/exif_jpeg.dart';

void main() {
  test('đọc toạ độ GPS trong ảnh (thứ tự byte Intel)', () {
    final gps = readExifGps(exifJpeg());
    expect(gps?.lat, closeTo(10.775, 1e-6));
    expect(gps?.lng, closeTo(106.69, 1e-6));
  });

  test('thứ tự byte Motorola, bán cầu Nam / Tây là số âm', () {
    final gps = readExifGps(
      exifJpeg(order: Endian.big, latRef: 'S', lngRef: 'W'),
    );
    expect(gps?.lat, closeTo(-10.775, 1e-6));
    expect(gps?.lng, closeTo(-106.69, 1e-6));
  });

  test('ảnh không có EXIF, ảnh hỏng, toạ độ 0,0: không có toạ độ', () {
    expect(readExifGps(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9])), isNull);
    expect(readExifGps(Uint8List.fromList([1, 2, 3])), isNull);
    expect(readExifGps(exifJpeg().sublist(0, 60)), isNull);
    expect(
      readExifGps(exifJpeg(lat: const [0, 0, 0], lng: const [0, 0, 0])),
      isNull,
    );
  });
}
