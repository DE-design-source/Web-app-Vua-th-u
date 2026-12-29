import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Logo VUA THẦU MAP (chữ trắng + vệt cam, chỉ dùng trên nền xanh đậm). Logo 29/12/2026 có sẵn chữ MAP.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.large = false});

  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Vua Thầu Map',
    excludeSemantics: true,
    child: Image.asset(
      'assets/images/logo_vuathau.png',
      height: large ? AppSize.iconLg : AppSize.icon,
    ),
  );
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
