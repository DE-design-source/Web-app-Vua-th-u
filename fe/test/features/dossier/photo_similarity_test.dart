import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:buildmap/features/dossier/photo_similarity.dart';
import 'package:flutter_test/flutter_test.dart';

const int _w = 160;
const int _h = 120;

/// Cảnh giả: nền chuyển sáng, vài khối đậm nhạt; [seed] đổi bố cục, [noise] làm nhiễu nhẹ,
/// [dx]/[dy] dời khung (điểm ảnh) như tay lệch khi chụp lại.
Uint8List _scene({
  int seed = 1,
  int noise = 0,
  bool stamp = false,
  int dx = 0,
  int dy = 0,
}) {
  final random = math.Random(seed);
  final blocks = [
    for (var i = 0; i < 6; i++)
      (
        random.nextInt(_w),
        random.nextInt(_h),
        20 + random.nextInt(40),
        random.nextInt(256),
      ),
  ];
  final jitter = math.Random(noise);
  final rgba = Uint8List(_w * _h * 4);
  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final sx = x + dx;
      final sy = y + dy;
      var v = (sx + sy).clamp(0, _w + _h) * 255 ~/ (_w + _h);
      for (final (bx, by, size, shade) in blocks) {
        if (sx >= bx && sx < bx + size && sy >= by && sy < by + size) {
          v = shade;
        }
      }
      final inStamp = y >= _h * 0.8 || x >= _w * 0.93;
      if (stamp && inStamp) v = (x * 37 + y * 11).isEven ? 255 : 0;
      if (noise > 0) v = (v + jitter.nextInt(7) - 3).clamp(0, 255);
      final i = (y * _w + x) * 4;
      rgba
        ..[i] = v
        ..[i + 1] = v
        ..[i + 2] = v
        ..[i + 3] = 255;
    }
  }
  return rgba;
}

Future<Uint8List> _png(Uint8List rgba) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: _w,
    height: _h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data?.buffer.asUint8List() ?? Uint8List(0);
}

void main() {
  test('chụp lại cùng khung, tay lệch nhẹ và nhiễu: quá giống', () {
    final first = photoFingerprintFromRgba(_scene(), _w, _h);
    final again = photoFingerprintFromRgba(
      _scene(noise: 2, dx: 5, dy: -3),
      _w,
      _h,
    );
    expect(
      photoSimilarity(first, again),
      greaterThanOrEqualTo(similarPhotoScore),
    );
  });

  test('chỉ khác vùng in chữ ở đáy và mép phải: quá giống', () {
    final first = photoFingerprintFromRgba(_scene(), _w, _h);
    final stamped = photoFingerprintFromRgba(_scene(stamp: true), _w, _h);
    expect(
      photoSimilarity(first, stamped),
      greaterThanOrEqualTo(similarPhotoScore),
    );
  });

  test('cảnh khác hẳn: dưới ngưỡng', () {
    final first = photoFingerprintFromRgba(_scene(), _w, _h);
    final other = photoFingerprintFromRgba(_scene(seed: 7), _w, _h);
    expect(photoSimilarity(first, other), lessThan(similarPhotoScore));
  });

  test('dấu ảnh sai độ dài thì không coi là giống', () {
    final first = photoFingerprintFromRgba(_scene(), _w, _h);
    expect(photoSimilarity(first, Uint8List(8)), 0);
    expect(photoFingerprintLength, first.length);
  });

  test('dữ liệu ảnh không khớp kích thước thì báo lỗi', () {
    expect(
      () => photoFingerprintFromRgba(Uint8List(4), 10, 10),
      throwsArgumentError,
    );
  });

  testWidgets('giải mã ảnh nén ra cùng dấu ảnh; ảnh hỏng trả null', (
    tester,
  ) async {
    final rgba = _scene();
    final result = await tester.runAsync(() async {
      final print = await photoFingerprintOf(await _png(rgba));
      final broken = await photoFingerprintOf(Uint8List.fromList([1, 2, 3]));
      return (print, broken);
    });
    final (print, broken) = result ?? (null, null);
    expect(print, isNotNull);
    expect(
      photoSimilarity(
        print ?? Uint8List(0),
        photoFingerprintFromRgba(rgba, _w, _h),
      ),
      greaterThan(0.99),
    );
    expect(broken, isNull);
  });
}
