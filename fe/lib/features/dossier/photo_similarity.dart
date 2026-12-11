import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Hai ảnh có điểm giống từ mức này trở lên coi là chụp lặp cùng một khung.
/// Hiệu chỉnh trên ảnh hồ sơ thật: ảnh chụp lại lệch tay (dời 4%, xoay 2°, phóng 5%, đổi sáng) đạt 96%;
/// các cặp đạt mức này trong cùng hồ sơ đều là ảnh chụp lặp, ảnh đổi góc thật sự dưới mức này.
const double similarPhotoScore = 0.9;

/// Phần ảnh dùng để so: bỏ dải chữ in ở đáy (22%) và dòng mã dọc mép phải (8%).
const double _keepHeight = 0.78;
const double _keepWidth = 0.92;

/// Lưới so (ô) và số ô được dời khi dò lệch tay.
const int _cells = 24;
const int _shift = 2;
const int _wide = _cells + 2 * _shift;

/// Phần giữa ảnh dùng làm mẫu, và các mức phóng thử (chụp gần / xa hơn một chút).
const double _base = 0.8;
const List<double> _zooms = [0.76, 0.8, 0.84];
const int _decodeSide = 256;

/// Độ dài dấu ảnh: lưới mẫu + mỗi mức phóng một lưới rộng.
const int photoFingerprintLength =
    _cells * _cells + 3 * _wide * _wide; // 3 = _zooms.length

/// Dấu ảnh (độ sáng 0-255 của các lưới) từ điểm ảnh RGBA [width] x [height].
Uint8List photoFingerprintFromRgba(Uint8List rgba, int width, int height) {
  if (width <= 0 || height <= 0 || rgba.length < width * height * 4) {
    throw ArgumentError('Dữ liệu ảnh không khớp kích thước.');
  }
  final gray = Float64List(width * height);
  for (var i = 0; i < gray.length; i++) {
    gray[i] =
        0.299 * rgba[i * 4] + 0.587 * rgba[i * 4 + 1] + 0.114 * rgba[i * 4 + 2];
  }
  final keepW = math.max(_wide, (width * _keepWidth).floor());
  final keepH = math.max(_wide, (height * _keepHeight).floor());
  final out = Uint8List(photoFingerprintLength);
  var at = 0;
  void grid(double frac, int cells) {
    final w = keepW * frac;
    final h = keepH * frac;
    final left = (keepW - w) / 2;
    final top = (keepH - h) / 2;
    for (var r = 0; r < cells; r++) {
      final y0 = (top + r * h / cells).floor();
      final y1 = math.min(
        height,
        math.max(y0 + 1, (top + (r + 1) * h / cells).floor()),
      );
      for (var c = 0; c < cells; c++) {
        final x0 = (left + c * w / cells).floor();
        final x1 = math.min(
          width,
          math.max(x0 + 1, (left + (c + 1) * w / cells).floor()),
        );
        var sum = 0.0;
        for (var y = y0; y < y1; y++) {
          for (var x = x0; x < x1; x++) {
            sum += gray[y * width + x];
          }
        }
        out[at++] = (sum / ((y1 - y0) * (x1 - x0))).round().clamp(0, 255);
      }
    }
  }

  grid(_base, _cells);
  for (final zoom in _zooms) {
    grid(zoom * _wide / _cells, _wide);
  }
  return out;
}

/// Điểm giống (-1..1) của hai dấu ảnh: tương quan tốt nhất khi dời / phóng nhẹ, xét cả hai chiều.
double photoSimilarity(Uint8List a, Uint8List b) {
  if (a.length != photoFingerprintLength ||
      b.length != photoFingerprintLength) {
    return 0;
  }
  return math.max(_oneWay(a, b), _oneWay(b, a));
}

double _oneWay(Uint8List wide, Uint8List base) {
  final target = _normalized(
    List<double>.generate(_cells * _cells, (i) => base[i].toDouble()),
  );
  var best = -1.0;
  for (var z = 0; z < _zooms.length; z++) {
    final offset = _cells * _cells + z * _wide * _wide;
    for (var dy = 0; dy <= 2 * _shift; dy++) {
      for (var dx = 0; dx <= 2 * _shift; dx++) {
        final window = List<double>.generate(_cells * _cells, (i) {
          final r = i ~/ _cells + dy;
          final c = i % _cells + dx;
          return wide[offset + r * _wide + c].toDouble();
        });
        final w = _normalized(window);
        var dot = 0.0;
        for (var i = 0; i < w.length; i++) {
          dot += w[i] * target[i];
        }
        best = math.max(best, dot);
      }
    }
  }
  return best;
}

List<double> _normalized(List<double> v) {
  final mean = v.reduce((x, y) => x + y) / v.length;
  var norm = 0.0;
  for (var i = 0; i < v.length; i++) {
    v[i] -= mean;
    norm += v[i] * v[i];
  }
  norm = math.sqrt(norm);
  if (norm == 0) return v;
  return [for (final x in v) x / norm];
}

/// Giải mã nhỏ rồi lấy dấu ảnh; null khi không đọc được ảnh (không chặn người dùng).
Future<Uint8List?> photoFingerprintOf(Uint8List encoded) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(encoded);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        final scale = math.min(1.0, _decodeSide / math.max(w, h));
        return ui.TargetImageSize(
          width: math.max(1, (w * scale).round()),
          height: math.max(1, (h * scale).round()),
        );
      },
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return null;
      return photoFingerprintFromRgba(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        image.width,
        image.height,
      );
    } finally {
      image.dispose();
    }
  } on Exception {
    return null;
  }
}

/// Lời nhắc khi [fingerprint] quá giống một ảnh trong [others] (theo thứ tự ảnh); rỗng khi khác hẳn.
String similarShotProblem(List<Uint8List?> others, Uint8List? fingerprint) {
  if (fingerprint == null) return '';
  for (final (i, other) in others.indexed) {
    if (other != null &&
        photoSimilarity(fingerprint, other) >= similarPhotoScore) {
      final label = '${i + 1}'.padLeft(2, '0');
      return 'Ảnh này gần giống ảnh $label vừa chụp, đổi góc chụp nhé.';
    }
  }
  return '';
}
