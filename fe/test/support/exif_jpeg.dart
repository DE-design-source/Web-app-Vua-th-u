import 'dart:typed_data';

/// JPEG tối thiểu có đoạn EXIF chứa GPS: [lat], [lng] dạng (độ, phút, giây*100).
Uint8List exifJpeg({
  Endian order = Endian.little,
  String latRef = 'N',
  String lngRef = 'E',
  List<int> lat = const [10, 46, 3000],
  List<int> lng = const [106, 41, 2400],
}) {
  final t = ByteData(128);
  t.setUint16(0, order == Endian.little ? 0x4949 : 0x4D4D);
  t.setUint16(2, 42, order);
  t.setUint32(4, 8, order);
  t.setUint16(8, 1, order);
  t
    ..setUint16(10, 0x8825, order)
    ..setUint16(12, 4, order)
    ..setUint32(14, 1, order)
    ..setUint32(18, 26, order);
  t.setUint16(26, 4, order);
  void entry(int k, int tag, int type, int count, int value) {
    final at = 28 + k * 12;
    t
      ..setUint16(at, tag, order)
      ..setUint16(at + 2, type, order)
      ..setUint32(at + 4, count, order)
      ..setUint32(at + 8, value, order);
  }

  entry(0, 1, 2, 2, 0);
  t.setUint8(28 + 8, latRef.codeUnitAt(0));
  entry(1, 2, 5, 3, 80);
  entry(2, 3, 2, 2, 0);
  t.setUint8(28 + 24 + 8, lngRef.codeUnitAt(0));
  entry(3, 4, 5, 3, 104);
  void dms(int at, List<int> v) {
    for (var k = 0; k < 3; k++) {
      t
        ..setUint32(at + k * 8, v[k], order)
        ..setUint32(at + k * 8 + 4, k == 2 ? 100 : 1, order);
    }
  }

  dms(80, lat);
  dms(104, lng);
  final tiff = t.buffer.asUint8List();
  return Uint8List.fromList([
    0xFF, 0xD8, 0xFF, 0xE1, //
    (tiff.length + 8) >> 8, (tiff.length + 8) & 0xFF,
    0x45, 0x78, 0x69, 0x66, 0, 0, //
    ...tiff,
    0xFF, 0xD9,
  ]);
}
