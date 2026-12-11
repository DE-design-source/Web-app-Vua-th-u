import 'dart:math' as math;
import 'dart:typed_data';

import 'package:buildmap/core/utils/jpeg_tables.dart';
import 'package:buildmap/core/utils/jpeg_writer.dart';

/// Nén ảnh RGBA 8 bit ([width] x [height], hàng liền nhau) thành JPEG baseline 4:2:0.
/// Viết thuần Dart để chạy như nhau trên Android, iOS và web (dart:ui chỉ xuất được PNG,
/// ảnh PNG 1920px nặng 3-6 MB; JPEG chất lượng 85 còn khoảng 0,4-1 MB).
Uint8List encodeJpeg(
  Uint8List rgba,
  int width,
  int height, {
  int quality = 85,
}) {
  if (width <= 0 || height <= 0 || width > 65535 || height > 65535) {
    throw ArgumentError('Kích thước ảnh không hợp lệ: $width x $height');
  }
  if (rgba.length < width * height * 4) {
    throw ArgumentError('Thiếu dữ liệu điểm ảnh');
  }
  return _JpegEncoder(quality.clamp(1, 100)).encode(rgba, width, height);
}

class _JpegEncoder {
  _JpegEncoder(int quality) {
    final scale = quality < 50 ? 5000 ~/ quality : 200 - quality * 2;
    _fillQuant(jpegLumaQuant, scale, _lumaQ, _lumaDiv);
    _fillQuant(jpegChromaQuant, scale, _chromaQ, _chromaDiv);
  }

  final Uint8List _lumaQ = Uint8List(64);
  final Uint8List _chromaQ = Uint8List(64);
  final Float64List _lumaDiv = Float64List(64);
  final Float64List _chromaDiv = Float64List(64);
  final JpegHuffman _dcLuma = JpegHuffman(jpegDcLumaCounts, jpegDcValues);
  final JpegHuffman _acLuma = JpegHuffman(jpegAcLumaCounts, jpegAcLumaValues);
  final JpegHuffman _dcChroma = JpegHuffman(jpegDcChromaCounts, jpegDcValues);
  final JpegHuffman _acChroma = JpegHuffman(
    jpegAcChromaCounts,
    jpegAcChromaValues,
  );
  final Float64List _block = Float64List(64);
  final Int32List _unit = Int32List(64);
  final JpegWriter _out = JpegWriter();

  /// Bảng lượng tử ghi vào tệp theo thứ tự zigzag; số chia gộp hệ số AAN theo thứ tự hàng-cột.
  static void _fillQuant(
    List<int> base,
    int scale,
    Uint8List zigzag,
    Float64List divisors,
  ) {
    for (var i = 0; i < 64; i++) {
      zigzag[jpegZigzag[i]] = ((base[i] * scale + 50) ~/ 100).clamp(1, 255);
    }
    for (var i = 0; i < 64; i++) {
      final aan = jpegAanScale[i >> 3] * jpegAanScale[i & 7];
      divisors[i] = 1 / (zigzag[jpegZigzag[i]] * aan * 8);
    }
  }

  Uint8List encode(Uint8List rgba, int w, int h) {
    final cw = (w + 1) >> 1;
    final ch = (h + 1) >> 1;
    final luma = Float32List(w * h);
    final cb = Float32List(cw * ch);
    final cr = Float32List(cw * ch);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = (y * w + x) * 4;
        final r = rgba[p];
        final g = rgba[p + 1];
        final b = rgba[p + 2];
        luma[y * w + x] = 0.299 * r + 0.587 * g + 0.114 * b - 128;
        final c = (y >> 1) * cw + (x >> 1);
        cb[c] += -0.168736 * r - 0.331264 * g + 0.5 * b;
        cr[c] += 0.5 * r - 0.418688 * g - 0.081312 * b;
      }
    }
    for (var y = 0; y < ch; y++) {
      final rows = 2 * y + 1 < h ? 2 : 1;
      for (var x = 0; x < cw; x++) {
        final n = rows * (2 * x + 1 < w ? 2 : 1);
        cb[y * cw + x] /= n;
        cr[y * cw + x] /= n;
      }
    }
    _header(w, h);
    var dcY = 0;
    var dcCb = 0;
    var dcCr = 0;
    for (var my = 0; my < h; my += 16) {
      for (var mx = 0; mx < w; mx += 16) {
        for (final (dx, dy) in const [(0, 0), (8, 0), (0, 8), (8, 8)]) {
          _load(luma, w, h, mx + dx, my + dy);
          dcY = _encodeUnit(_lumaDiv, dcY, _dcLuma, _acLuma);
        }
        _load(cb, cw, ch, mx >> 1, my >> 1);
        dcCb = _encodeUnit(_chromaDiv, dcCb, _dcChroma, _acChroma);
        _load(cr, cw, ch, mx >> 1, my >> 1);
        dcCr = _encodeUnit(_chromaDiv, dcCr, _dcChroma, _acChroma);
      }
    }
    _out
      ..flushBits()
      ..word(0xFFD9);
    return _out.takeBytes();
  }

  /// Khối 8x8 bắt đầu ở ([x0], [y0]); ra ngoài mép ảnh thì lặp điểm ở mép.
  void _load(Float32List plane, int pw, int ph, int x0, int y0) {
    for (var r = 0; r < 8; r++) {
      final row = math.min(y0 + r, ph - 1) * pw;
      for (var c = 0; c < 8; c++) {
        _block[r * 8 + c] = plane[row + math.min(x0 + c, pw - 1)];
      }
    }
  }

  int _encodeUnit(
    Float64List divisors,
    int previousDc,
    JpegHuffman dc,
    JpegHuffman ac,
  ) {
    _forwardDct(_block, 0, 1);
    _forwardDct(_block, 0, 8);
    for (var i = 0; i < 64; i++) {
      final v = _block[i] * divisors[i];
      final q = v > 0 ? (v + 0.5).toInt() : (v - 0.5).toInt();
      _unit[jpegZigzag[i]] = i == 0
          ? q.clamp(-2047, 2047)
          : q.clamp(-1023, 1023);
    }
    final diff = _unit[0] - previousDc;
    _out.value(dc, 0, diff);
    var end = 63;
    while (end > 0 && _unit[end] == 0) {
      end--;
    }
    var i = 1;
    while (i <= end) {
      final start = i;
      while (_unit[i] == 0) {
        i++;
      }
      var zeros = i - start;
      for (; zeros >= 16; zeros -= 16) {
        _out.bits(ac.codes[0xF0], ac.sizes[0xF0]);
      }
      _out.value(ac, zeros, _unit[i]);
      i++;
    }
    if (end != 63) _out.bits(ac.codes[0], ac.sizes[0]);
    return _unit[0];
  }

  /// DCT nhanh AAN trên 8 hàng ([step] 1) hoặc 8 cột ([step] 8).
  static void _forwardDct(Float64List d, int offset, int step) {
    final stride = step == 1 ? 8 : 1;
    for (var k = 0; k < 8; k++) {
      final o = offset + k * stride;
      final t0 = d[o] + d[o + 7 * step];
      final t7 = d[o] - d[o + 7 * step];
      final t1 = d[o + step] + d[o + 6 * step];
      final t6 = d[o + step] - d[o + 6 * step];
      final t2 = d[o + 2 * step] + d[o + 5 * step];
      final t5 = d[o + 2 * step] - d[o + 5 * step];
      final t3 = d[o + 3 * step] + d[o + 4 * step];
      final t4 = d[o + 3 * step] - d[o + 4 * step];
      var t10 = t0 + t3;
      final t13 = t0 - t3;
      var t11 = t1 + t2;
      var t12 = t1 - t2;
      d[o] = t10 + t11;
      d[o + 4 * step] = t10 - t11;
      final z1 = (t12 + t13) * 0.707106781;
      d[o + 2 * step] = t13 + z1;
      d[o + 6 * step] = t13 - z1;
      t10 = t4 + t5;
      t11 = t5 + t6;
      t12 = t6 + t7;
      final z5 = (t10 - t12) * 0.382683433;
      final z2 = 0.541196100 * t10 + z5;
      final z4 = 1.306562965 * t12 + z5;
      final z3 = t11 * 0.707106781;
      final z11 = t7 + z3;
      final z13 = t7 - z3;
      d[o + 5 * step] = z13 + z2;
      d[o + 3 * step] = z13 - z2;
      d[o + step] = z11 + z4;
      d[o + 7 * step] = z11 - z4;
    }
  }

  /// SOI, JFIF, bảng lượng tử, SOF0 (Y lấy mẫu 2x2), bảng Huffman, SOS.
  void _header(int w, int h) {
    _out
      ..word(0xFFD8)
      ..word(0xFFE0)
      ..bytes(jpegJfif)
      ..word(0xFFDB)
      ..word(132)
      ..byte(0)
      ..bytes(_lumaQ)
      ..byte(1)
      ..bytes(_chromaQ)
      ..word(0xFFC0)
      ..bytes([0, 17, 8, h >> 8, h & 0xFF, w >> 8, w & 0xFF, 3])
      ..bytes(const [1, 0x22, 0, 2, 0x11, 1, 3, 0x11, 1])
      ..word(0xFFC4)
      ..word(418);
    _table(0x00, jpegDcLumaCounts, jpegDcValues);
    _table(0x10, jpegAcLumaCounts, jpegAcLumaValues);
    _table(0x01, jpegDcChromaCounts, jpegDcValues);
    _table(0x11, jpegAcChromaCounts, jpegAcChromaValues);
    _out
      ..word(0xFFDA)
      ..bytes(const [0, 12, 3, 1, 0x00, 2, 0x11, 3, 0x11, 0, 0x3F, 0]);
  }

  void _table(int id, List<int> counts, List<int> values) {
    _out
      ..byte(id)
      ..bytes(counts)
      ..bytes(values);
  }
}
