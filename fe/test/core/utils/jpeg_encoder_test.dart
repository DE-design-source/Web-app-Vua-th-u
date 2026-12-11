import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:buildmap/core/utils/jpeg_encoder.dart';
import 'package:buildmap/core/utils/jpeg_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ảnh thử: dải màu chéo + ô vuông đỏ, kích thước lẻ để thử mép khối 16x16.
Uint8List _sample(int w, int h) {
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = (y * w + x) * 4;
      final square = x > w ~/ 4 && x < w ~/ 2 && y > h ~/ 4 && y < h ~/ 2;
      rgba[p] = square ? 220 : (x * 255 ~/ w);
      rgba[p + 1] = square ? 30 : (y * 255 ~/ h);
      rgba[p + 2] = square ? 40 : 128;
      rgba[p + 3] = 255;
    }
  }
  return rgba;
}

Future<ByteData> _decode(Uint8List jpeg) async {
  final codec = await ui.instantiateImageCodec(jpeg);
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData();
  image.dispose();
  return data ?? ByteData(0);
}

void main() {
  test('bảng Huffman chuẩn đủ số giá trị', () {
    int sum(List<int> l) => l.fold(0, (a, b) => a + b);
    expect(sum(jpegDcLumaCounts), jpegDcValues.length);
    expect(sum(jpegDcChromaCounts), jpegDcValues.length);
    expect(sum(jpegAcLumaCounts), jpegAcLumaValues.length);
    expect(sum(jpegAcChromaCounts), jpegAcChromaValues.length);
  });

  test('ra tệp JPEG (SOI ... EOI)', () {
    final jpeg = encodeJpeg(_sample(37, 21), 37, 21);
    expect(jpeg.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
    expect(jpeg.sublist(jpeg.length - 2), [0xFF, 0xD9]);
  });

  test('kích thước sai thì báo lỗi', () {
    expect(() => encodeJpeg(Uint8List(4), 2, 2), throwsArgumentError);
    expect(() => encodeJpeg(Uint8List(0), 0, 0), throwsArgumentError);
  });

  testWidgets('giải nén lại gần đúng ảnh gốc, nhẹ hơn nhiều', (tester) async {
    const w = 101;
    const h = 67;
    final source = _sample(w, h);
    final jpeg = encodeJpeg(source, w, h);
    expect(jpeg.length, lessThan(source.length ~/ 4));
    final decoded = await tester.runAsync(() => _decode(jpeg)) ?? ByteData(0);
    expect(decoded.lengthInBytes, w * h * 4);
    var error = 0;
    for (var i = 0; i < w * h * 4; i++) {
      if (i % 4 == 3) continue;
      final d = (decoded.getUint8(i) - source[i]).abs();
      error += d;
    }
    expect(error / (w * h * 3), lessThan(4));
    // giữa ô đỏ (màu lấy mẫu 4:2:0 chỉ lệch ở mép ô)
    final mid = ((h * 3 ~/ 8) * w + w * 3 ~/ 8) * 4;
    expect(decoded.getUint8(mid), closeTo(220, 12));
    expect(decoded.getUint8(mid + 1), closeTo(30, 12));
    expect(decoded.getUint8(mid + 2), closeTo(40, 12));
  });
}
