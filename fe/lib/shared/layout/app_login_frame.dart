import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_brand.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung đăng nhập, đăng ký: đầu trang xanh đậm, thẻ trắng đè lên.
class AppLoginFrame extends StatelessWidget {
  const AppLoginFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s6,
        AppSpace.s5,
        AppSpace.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s2,
        children: [
          if (canPop) const SizedBox(height: AppSize.control),
          const AppLogo(large: true),
          const SizedBox(height: AppSpace.s4),
          AppText(
            title,
            size: AppTextSize.display,
            tone: AppTone.onBrand,
            bold: true,
          ),
          AppText(subtitle, tone: AppTone.onBrandMuted),
        ],
      ),
    );
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBrandBackground(
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.topCenter,
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _maxWidth),
                        child: SizedBox(width: double.infinity, child: header),
                      ),
                    ),
                    if (canPop)
                      BackButton(color: AppColors.of(context).onBrand),
                  ],
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -AppSpace.s8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s4,
                    ),
                    child: AppCard(child: child),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
