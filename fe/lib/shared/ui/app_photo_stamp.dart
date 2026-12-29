import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/jpeg_encoder.dart';
import 'package:buildmap/shared/ui/app_photo_brand_stamp.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

export 'package:buildmap/shared/ui/app_photo_brand_stamp.dart'
    show AppStampBrand;

/// Ảnh chụp của app luôn 3:4 (cầm dọc) hoặc 4:3 (cầm ngang): vùng giữa ảnh, cắt bớt phần thừa.
Rect appPhotoCropRect(double width, double height) {
  final target = height >= width ? 3 / 4 : 4 / 3;
  if (width / height > target) {
    final w = height * target;
    return Rect.fromLTWH((width - w) / 2, 0, w, height);
  }
  final h = width / target;
  return Rect.fromLTWH(0, (height - h) / 2, width, h);
}

/// In chữ không ra ảnh dùng được (máy trả ảnh trống / hỏng sau vài lần thử).
class AppPhotoStampException implements Exception {
  const AppPhotoStampException();
}

/// In chữ xác thực vào ảnh vừa chụp, như app Vua Thầu: góc dưới trái giờ và vị trí có vạch vàng,
/// góc dưới phải logo "100% Chân thực", mép phải dòng dọc "mã Vua Thầu Verified".
/// Trả về JPEG chất lượng [quality] (PNG cùng cỡ nặng gấp 5-8 lần, tải chậm khi mạng yếu).
/// Có máy đôi khi trả ảnh gần như trong suốt: kiểm tra rồi làm lại, vẫn hỏng thì báo [AppPhotoStampException].
/// Có [brand] (nhật ký nhà thầu): in dải chữ logo / tên công ty thay cho logo Vua Thầu và mã dọc.
Future<Uint8List> stampAppPhoto(
  Uint8List source, {
  required List<String> lines,
  required String code,
  int maxSide = 1920,
  int quality = 85,
  int attempts = 3,
  AppStampBrand? brand,
}) async {
  for (var i = 0; i < attempts; i++) {
    final jpeg = await _stampOnce(source, lines, code, maxSide, brand, quality);
    if (jpeg != null) return jpeg;
  }
  throw const AppPhotoStampException();
}

/// Ảnh hỏng: quá 2% điểm (lấy mẫu) không đặc. Ảnh camera luôn đặc hoàn toàn.
bool isBrokenRgba(ByteData rgba) {
  final pixels = rgba.lengthInBytes ~/ 4;
  if (pixels == 0) return true;
  final step = math.max(1, pixels ~/ 4000);
  var samples = 0;
  var clear = 0;
  for (var p = 0; p < pixels; p += step) {
    samples++;
    if (rgba.getUint8(p * 4 + 3) < 255) clear++;
  }
  return clear * 50 > samples;
}

Future<Uint8List?> _stampOnce(
  Uint8List source,
  List<String> lines,
  String code,
  int maxSide,
  AppStampBrand? brand,
  int quality,
) async {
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
  final photo = (await codec.getNextFrame()).image;
  final logo = brand == null
      ? await _loadLogo()
      : await _decodeLogo(brand.logo);
  final crop = appPhotoCropRect(
    photo.width.toDouble(),
    photo.height.toDouble(),
  );
  final outW = crop.width.round();
  final outH = crop.height.round();
  final w = outW.toDouble();
  final h = outH.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawImageRect(photo, crop, Rect.fromLTWH(0, 0, w, h), Paint());
  if (brand == null) {
    _StampPainter(
      lines: lines,
      code: code,
      logo: logo,
    ).paint(canvas, Size(w, h));
  } else {
    paintAppBrandStamp(
      canvas,
      Size(w, h),
      lines: lines,
      brand: brand,
      logo: logo,
    );
  }
  final stamped = await recorder.endRecording().toImage(outW, outH);
  photo.dispose();
  logo?.dispose();
  try {
    final raw = await stamped.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (raw == null || isBrokenRgba(raw)) return null;
    // máy thật: nén ở isolate riêng cho khung ngắm không khựng; web chạy ngay tại chỗ
    return await compute(_jpeg, (
      raw.buffer.asUint8List(raw.offsetInBytes, raw.lengthInBytes),
      stamped.width,
      stamped.height,
      quality,
    ));
  } finally {
    stamped.dispose();
  }
}

Uint8List _jpeg((Uint8List, int, int, int) image) =>
    encodeJpeg(image.$1, image.$2, image.$3, quality: image.$4);

/// Mã ngẫu nhiên 14 ký tự in dọc mép ảnh.
String newAppStampCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = math.Random.secure();
  return List.generate(
    14,
    (_) => alphabet[random.nextInt(alphabet.length)],
  ).join();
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

class _StampPainter {
  const _StampPainter({
    required this.lines,
    required this.code,
    required this.logo,
  });

  final List<String> lines;
  final String code;
  final ui.Image? logo;

  /// Cỡ chữ theo cạnh ngắn của ảnh, để ảnh to hay nhỏ đều cân.
  void paint(Canvas canvas, Size size) {
    final colors = AppColors.light;
    final unit = math.min(size.width, size.height) / 28;
    final shadow = [
      Shadow(color: colors.media.withValues(alpha: 0.6), blurRadius: unit / 4),
    ];
    TextPainter text(String value, double fontSize, {FontWeight? weight}) =>
        TextPainter(
          text: TextSpan(
            text: value,
            style: TextStyle(
              fontFamily: AppFont.family,
              fontSize: fontSize,
              fontWeight: weight ?? AppFont.regular,
              color: colors.onBrand,
              height: AppFont.lineTight,
              shadows: shadow,
            ),
          ),
          textDirection: TextDirection.ltr,
        );

    final margin = unit * 1.2;
    final barGap = unit * 0.6;
    final blockWidth = size.width * 0.62;
    final painters = [
      for (final line in lines)
        text(line, unit * 0.75)..layout(maxWidth: blockWidth),
    ];
    final lineGap = unit * 0.45;
    final blockHeight =
        painters.fold<double>(0, (sum, p) => sum + p.height) +
        lineGap * (painters.length - 1);
    var y = size.height - margin - blockHeight;
    canvas.drawRect(
      Rect.fromLTWH(margin, y, unit * 0.16, blockHeight),
      Paint()..color = colors.accent,
    );
    for (final p in painters) {
      p.paint(canvas, Offset(margin + barGap, y));
      y += p.height + lineGap;
    }

    final caption = text('100% Chân thực', unit * 0.5)..layout();
    final right = size.width - margin;
    final captionTop = size.height - margin - caption.height;
    caption.paint(canvas, Offset(right - caption.width, captionTop));
    final image = logo;
    if (image != null) {
      final logoHeight = unit * 1.1;
      final logoWidth = logoHeight * image.width / image.height;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(
          right - logoWidth,
          captionTop - logoHeight - unit * 0.15,
          logoWidth,
          logoHeight,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }

    final vertical = text('$code   Vua Thầu Verified', unit * 0.5)..layout();
    canvas
      ..save()
      ..translate(size.width - unit * 0.9, size.height * 0.55)
      ..rotate(-math.pi / 2);
    vertical.paint(canvas, Offset(0, -vertical.height / 2));
    canvas.restore();
  }
}
