import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_brand.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung đăng nhập: đầu trang xanh đậm có logo và khẩu hiệu, thẻ trắng đè lên,
/// [below] dưới thẻ, [footer] cuối trang.
class AppLoginFrame extends StatelessWidget {
  const AppLoginFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.tagline =
        'Nhật ký công trình có ngày giờ & GPS\ncho nhà thầu và chủ nhà',
    this.below,
    this.footer,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final String tagline;
  final Widget? below;
  final Widget? footer;

  static const double _maxWidth = 480;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);
    final below = this.below;
    final footer = this.footer;
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s5,
        AppSpace.s8,
        AppSpace.s5,
        AppSpace.s12,
      ),
      child: Column(
        spacing: AppSpace.s3,
        children: [
          const AppLogo(large: true),
          AppText(tagline, tone: AppTone.onBrand, align: TextAlign.center),
        ],
      ),
    );
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppRadius.xl),
              ),
              child: AppBrandBackground(
                child: SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      Align(
                        alignment: Alignment.topCenter,
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: _maxWidth,
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: header,
                          ),
                        ),
                      ),
                      if (canPop)
                        BackButton(color: AppColors.of(context).onBrand),
                    ],
                  ),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s4,
                      children: [
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.s2,
                            children: [
                              AppText(
                                title,
                                size: AppTextSize.title,
                                bold: true,
                              ),
                              AppText(subtitle, tone: AppTone.muted),
                              const SizedBox(height: AppSpace.s2),
                              child,
                            ],
                          ),
                        ),
                        ?below,
                        if (footer != null) ...[
                          const SizedBox(height: AppSpace.s8),
                          footer,
                        ],
                      ],
                    ),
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
