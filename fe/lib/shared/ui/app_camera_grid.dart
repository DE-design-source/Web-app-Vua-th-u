import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Lưới căn khung chia ba (2 vạch dọc, 2 vạch ngang) phủ lên khung ngắm; không nhận chạm.
class AppCameraGrid extends StatelessWidget {
  const AppCameraGrid({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      painter: _ThirdsPainter(
        AppColors.of(context).onBrand.withValues(alpha: 0.25),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

class _ThirdsPainter extends CustomPainter {
  const _ThirdsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var k = 1; k < 3; k++) {
      final x = size.width * k / 3;
      final y = size.height * k / 3;
      canvas
        ..drawLine(Offset(x, 0), Offset(x, size.height), paint)
        ..drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_ThirdsPainter old) => old.color != color;
}
