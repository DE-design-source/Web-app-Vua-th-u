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
        AppSpace.s12 + AppSpace.s4,
        AppSpace.s5,
        AppSpace.s12 + AppSpace.s4,
      ),
      child: Column(
        spacing: AppSpace.s3,
        children: [
          const AppLogo(large: true, showMap: false),
          AppText(tagline, tone: AppTone.onBrand, align: TextAlign.center),
        ],
      ),
    );
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverList.list(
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
                        if (canPop) const _BackButton(),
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
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Thiết kế: dòng điều khoản nằm sát đáy màn hình.
          if (footer != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: footer,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Nút quay lại tròn, nền xanh nhạt trên dải xanh đầu trang.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s3),
      child: Material(
        color: c.brandSoft,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: BackButton(color: c.onBrand),
      ),
    );
  }
}
