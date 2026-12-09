import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung của mọi màn hình: đầu trang xanh đậm chuyển màu, tiêu đề hai dòng.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.showLogo = false,
    this.actions = const [],
    this.floating,
    this.bottom,
    this.band = false,
    this.header,
    this.headerHeight = AppSize.control,
  });

  final String title;
  final String? subtitle;

  /// Trang gốc của tab: icon app vuông bên trái tiêu đề, không có nút quay lại.
  final bool showLogo;
  final Widget body;
  final List<Widget> actions;
  final Widget? floating;

  /// Thanh nút cố định dưới trang.
  final Widget? bottom;

  /// Dải xanh nối dài đầu trang để thẻ đầu tiên của nội dung đè lên.
  final bool band;

  /// Hàng nằm trong dải xanh ngay dưới tiêu đề, vd ô tìm kiếm, cao [headerHeight].
  final Widget? header;
  final double headerHeight;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final back =
        !showLogo && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSize.header + AppSpace.s3,
        automaticallyImplyLeading: !showLogo,
        titleSpacing: back ? 0 : AppSpace.s4,
        flexibleSpace: _Gradient(colors: c),
        title: _Title(title: title, subtitle: subtitle, showLogo: showLogo),
        bottom: switch (header) {
          final row? => PreferredSize(
            preferredSize: Size.fromHeight(headerHeight + AppSpace.s4),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s4,
                0,
                AppSpace.s4,
                AppSpace.s4,
              ),
              child: SizedBox(height: headerHeight, child: row),
            ),
          ),
          null => null,
        },
        actions: [
          ...actions,
          const SizedBox(width: AppSpace.s2),
        ],
      ),
      body: SafeArea(
        child: band
            ? Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: AppSpace.s12,
                    child: _Gradient(colors: c),
                  ),
                  Positioned.fill(child: body),
                ],
              )
            : body,
      ),
      floatingActionButton: floating,
      bottomNavigationBar: bottom == null
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: c.surface,
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s3),
                  child: bottom,
                ),
              ),
            ),
    );
  }
}

class _Gradient extends StatelessWidget {
  const _Gradient({required this.colors});

  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.brandStrong, colors.brand, colors.brandSoft],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.title,
    required this.subtitle,
    required this.showLogo,
  });

  final String title;
  final String? subtitle;
  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    final sub = subtitle;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          title,
          size: AppTextSize.large,
          tone: AppTone.onBrand,
          bold: true,
          maxLines: 1,
        ),
        if (sub != null)
          AppText(
            sub,
            size: AppTextSize.small,
            tone: AppTone.onBrandMuted,
            maxLines: 1,
          ),
      ],
    );
    if (!showLogo) return text;
    return Row(
      spacing: AppSpace.s3,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Image.asset(
            'assets/images/app_icon.png',
            width: AppSize.iconLg,
            height: AppSize.iconLg,
            semanticLabel: 'Vua Thầu Map',
          ),
        ),
        Flexible(child: text),
      ],
    );
  }
}
