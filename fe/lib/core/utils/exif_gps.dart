import 'dart:typed_data';

/// Toạ độ GPS ghi trong ảnh JPEG (EXIF); null khi ảnh không có, hỏng hoặc toạ độ vô lý.
({double lat, double lng})? readExifGps(Uint8List bytes) {
  try {
    final data = ByteData.sublistView(bytes);
    final tiff = _exifStart(data);
    return tiff == null ? null : _gps(data, tiff);
  } on RangeError {
    return null;
  }
}

/// Vị trí đầu khối TIFF trong đoạn APP1 "Exif\0\0".
int? _exifStart(ByteData d) {
  if (d.getUint16(0) != 0xFFD8) return null;
  var at = 2;
  while (at + 4 <= d.lengthInBytes && d.getUint8(at) == 0xFF) {
    final marker = d.getUint8(at + 1);
    if (marker == 0xDA || marker == 0xD9) return null;
    final size = d.getUint16(at + 2);
    if (marker == 0xE1 &&
        d.getUint32(at + 4) == 0x45786966 && // "Exif"
        d.getUint16(at + 8) == 0) {
      return at + 10;
    }
    at += 2 + size;
  }
  return null;
}

({double lat, double lng})? _gps(ByteData d, int tiff) {
  final order = switch (d.getUint16(tiff)) {
    0x4949 => Endian.little,
    0x4D4D => Endian.big,
    _ => null,
  };
  if (order == null) return null;
  int u16(int at) => d.getUint16(at, order);
  int u32(int at) => d.getUint32(at, order);

  /// Ô (tag) trong một IFD: vị trí của 12 byte mô tả, null khi không có.
  int? entry(int ifd, int tag) {
    final count = u16(ifd);
    for (var k = 0; k < count; k++) {
      final at = ifd + 2 + k * 12;
      if (u16(at) == tag) return at;
    }
    return null;
  }

  final ifd0 = tiff + u32(tiff + 4);
  final pointer = entry(ifd0, 0x8825);
  if (pointer == null) return null;
  final gps = tiff + u32(pointer + 8);

  /// Độ, phút, giây (3 số hữu tỉ) đổi ra độ thập phân; [refTag] 'S' / 'W' là số âm.
  double? coordinate(int refTag, int valueTag) {
    final ref = entry(gps, refTag);
    final value = entry(gps, valueTag);
    if (ref == null || value == null || u32(value + 4) != 3) return null;
    final at = tiff + u32(value + 8);
    double part(int k) {
      final den = u32(at + k * 8 + 4);
      return den == 0 ? 0 : u32(at + k * 8) / den;
    }

    final deg = part(0) + part(1) / 60 + part(2) / 3600;
    final sign = String.fromCharCode(d.getUint8(ref + 8));
    return sign == 'S' || sign == 'W' ? -deg : deg;
  }

  final lat = coordinate(1, 2);
  final lng = coordinate(3, 4);
  if (lat == null || lng == null) return null;
  if (lat.abs() > 90 || lng.abs() > 180 || (lat == 0 && lng == 0)) {
    return null;
  }
  return (lat: lat, lng: lng);
}
