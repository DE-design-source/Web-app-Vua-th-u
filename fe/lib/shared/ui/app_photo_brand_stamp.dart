import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Thương hiệu nhà thầu in lên ảnh nhật ký thay cho logo Vua Thầu.
class AppStampBrand {
  const AppStampBrand({
    required this.name,
    this.logo,
    this.scale = 1,
    this.badge = false,
  });

  /// Tên công ty hoặc tên thương hiệu (dùng khi không có [logo]).
  final String name;

  /// Ảnh logo công ty (PNG/JPG), thay cho tên dạng chữ.
  final Uint8List? logo;

  /// Cỡ logo / tên: 0.8 nhỏ, 1 vừa, 1.25 lớn.
  final double scale;

  /// Nhãn "Vua Thầu xác minh" ở góc trên phải.
  final bool badge;
}

/// Dải chữ nhà thầu: logo / tên công ty bên trái | vạch dọc | giờ, địa chỉ, toạ độ bên phải, sát đáy ảnh.
void paintAppBrandStamp(
  Canvas canvas,
  Size size, {
  required List<String> lines,
  required AppStampBrand brand,
  ui.Image? logo,
}) {
  final colors = AppColors.light;
  final w = size.width;
  final h = size.height;
  final u = math.min(w, h) / 100;
  final shade = Rect.fromLTWH(0, h - 26 * u, w, 26 * u);
  canvas.drawRect(
    shade,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          colors.media.withValues(alpha: 0),
          colors.media.withValues(alpha: 0.55),
        ],
      ).createShader(shade),
  );
  TextPainter text(
    String value,
    double fontSize,
    FontWeight weight, {
    Color? color,
    int maxLines = 2,
    double? maxWidth,
  }) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: AppFont.family,
        fontSize: fontSize,
        fontWeight: weight,
        color: color ?? colors.onBrand,
        height: AppFont.lineTight,
        shadows: [
          Shadow(color: colors.media.withValues(alpha: 0.6), blurRadius: u),
        ],
      ),
    ),
    maxLines: maxLines,
    ellipsis: '…',
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth ?? double.infinity);

  final k = brand.scale.clamp(0.6, 1.5);
  final maxBrand = 0.36 * w * k.clamp(0.8, 1.25);
  final x = 4.5 * u;
  var logoW = 0.0;
  var logoH = 0.0;
  if (logo != null && logo.width > 0 && logo.height > 0) {
    logoH = 13.5 * u * k;
    logoW = logoH * logo.width / logo.height;
    if (logoW > maxBrand) {
      logoW = maxBrand;
      logoH = logoW * logo.height / logo.width;
    }
  }
  final name = brand.name.trim();
  TextPainter? title;
  if (logo == null && name.isNotEmpty) {
    title = text(name, 6.4 * u * k, AppFont.bold, maxWidth: maxBrand);
    if (title.computeLineMetrics().length > 1) {
      title = text(name, 5 * u * k, AppFont.bold, maxWidth: maxBrand);
    }
  }
  final brandW = logo != null ? logoW : title?.width ?? 0;
  final dividerX = x + brandW + 3.2 * u;
  final infoX = dividerX + 3.2 * u;
  final infoW = math.max(10 * u, w - infoX - 3.5 * u);
  final painters = [
    for (final line in lines)
      text(line, 3.3 * u, AppFont.medium, maxWidth: infoW),
  ];
  final gap = 0.6 * u;
  final blockH =
      painters.fold<double>(0, (sum, p) => sum + p.height) +
      gap * math.max(0, painters.length - 1);
  final bottom = h - 4.2 * u;
  final top = bottom - blockH;
  var y = top;
  for (final p in painters) {
    p.paint(canvas, Offset(infoX, y));
    y += p.height + gap;
  }
  canvas.drawRect(
    Rect.fromLTWH(
      dividerX,
      top - 0.6 * u,
      math.max(1, 0.28 * u),
      blockH + 1.2 * u,
    ),
    Paint()..color = colors.onBrand.withValues(alpha: 0.85),
  );
  final mid = (top + bottom) / 2;
  final image = logo;
  if (image != null) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(x, mid - logoH / 2, logoW, logoH),
      Paint()..filterQuality = FilterQuality.medium,
    );
  } else if (title != null) {
    title.paint(canvas, Offset(x, mid - title.height / 2));
  }
  if (brand.badge) {
    final label = text(
      '✓ Vua Thầu xác minh',
      2.6 * u,
      AppFont.bold,
      color: colors.accent,
      maxLines: 1,
    );
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        w - 2.5 * u - label.width - 3.2 * u,
        2.5 * u,
        label.width + 3.2 * u,
        label.height + 2.2 * u,
      ),
      Radius.circular(label.height),
    );
    canvas.drawRRect(
      pill,
      Paint()..color = colors.media.withValues(alpha: 0.55),
    );
    label.paint(canvas, Offset(pill.left + 1.6 * u, pill.top + 1.1 * u));
  }
}
