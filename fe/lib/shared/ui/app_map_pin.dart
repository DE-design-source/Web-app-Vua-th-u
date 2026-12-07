import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Ghim công trình giống bản đồ web Vua Thầu Map: giọt nước, chấm trắng giữa, đuôi nhọn chỉ đúng vị trí.
/// Đặt vào `Marker` với `alignment: Alignment.topCenter` để đuôi ghim nằm ở toạ độ.
class AppMapPin extends StatelessWidget {
  const AppMapPin({
    super.key,
    required this.color,
    this.label,
    this.onTap,
    this.small = false,
  });

  /// Màu ghim, lấy từ token (pinRecent, pinStale, pinMine...).
  final Color color;

  /// Nhãn cho trình đọc màn hình; có onTap thì bắt buộc nên có.
  final String? label;
  final VoidCallback? onTap;

  /// Ghim nhỏ dùng trong chú thích / chip lọc.
  final bool small;

  /// Kích thước ghim lớn (theo tỉ lệ 32x42 của SVG trên web).
  static const Size size = Size(AppSize.grid, AppSize.grid * _ratio);
  static const double _ratio = 42 / 32;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final w = small ? AppSize.icon * 0.7 : AppSize.grid;
    final pin = CustomPaint(
      size: Size(w, w * _ratio),
      painter: _PinPainter(fill: color, dot: c.onBrand, edge: c.overlay),
    );
    final sized = onTap == null
        ? pin
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: AppSize.control,
              height: AppSize.control,
              child: Align(alignment: Alignment.bottomCenter, child: pin),
            ),
          );
    return Semantics(
      label: label,
      button: onTap != null,
      image: onTap == null,
      excludeSemantics: true,
      child: sized,
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter({
    required this.fill,
    required this.dot,
    required this.edge,
  });

  final Color fill;
  final Color dot;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    // Toạ độ theo viewBox 0 0 32 42 của ghim web (SiteMap.jsx PIN).
    canvas.scale(size.width / 32, size.height / 42);
    final path = Path()
      ..moveTo(16, 1.5)
      ..cubicTo(8.3, 1.5, 2, 7.7, 2, 15.4)
      ..cubicTo(2, 25.8, 16, 40.5, 16, 40.5)
      ..cubicTo(16, 40.5, 30, 25.8, 30, 15.4)
      ..cubicTo(30, 7.7, 23.7, 1.5, 16, 1.5)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(const Offset(16, 15.4), 6.2, Paint()..color = dot);
  }

  @override
  bool shouldRepaint(_PinPainter old) =>
      old.fill != fill || old.dot != dot || old.edge != edge;
}
