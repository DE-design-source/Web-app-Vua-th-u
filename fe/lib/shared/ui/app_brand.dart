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

/// Nền xanh đậm chuyển màu của màn đăng nhập (không kẻ ô).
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
      child: child,
    );
  }
}
