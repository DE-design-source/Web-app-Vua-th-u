import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Logo VUA THẦU | MAP (chữ trắng, chỉ dùng trên nền xanh đậm).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.large = false, this.showMap = true});

  final bool large;

  /// Chữ "| MAP" sau logo; màn đăng nhập theo thiết kế chỉ có logo.
  final bool showMap;

  @override
  Widget build(BuildContext context) {
    final height = large ? AppSize.iconLg : AppSize.icon;
    return Semantics(
      label: 'Vua Thầu Map',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s2,
        children: [
          Image.asset('assets/images/logo_vuathau.png', height: height),
          if (showMap)
            AppText(
              '| MAP',
              size: large ? AppTextSize.large : AppTextSize.caption,
              tone: AppTone.accent,
              bold: true,
            ),
        ],
      ),
    );
  }
}

/// Nền xanh đậm kẻ ô như màn đăng nhập Vua Thầu.
class AppBrandBackground extends StatelessWidget {
  const AppBrandBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [c.brandSoft, c.brand, c.brandStrong],
        ),
      ),
      child: CustomPaint(painter: _GridPainter(c.brandLine), child: child),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = AppSize.grid; x < size.width; x += AppSize.grid) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = AppSize.grid; y < size.height; y += AppSize.grid) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
