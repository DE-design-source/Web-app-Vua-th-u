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
  });

  final String title;
  final String? subtitle;

  /// Trang gốc của tab: logo nhỏ phía trên tiêu đề, không có nút quay lại.
  final bool showLogo;
  final Widget body;
  final List<Widget> actions;
  final Widget? floating;

  /// Thanh nút cố định dưới trang.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSize.header + AppSpace.s3,
        automaticallyImplyLeading: !showLogo,
        titleSpacing: showLogo ? AppSpace.s4 : 0,
        flexibleSpace: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [c.brandStrong, c.brand, c.brandSoft],
            ),
          ),
        ),
        title: _Title(title: title, subtitle: subtitle, showLogo: showLogo),
        actions: [
          ...actions,
          const SizedBox(width: AppSpace.s2),
        ],
      ),
      body: SafeArea(child: body),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showLogo)
          Image.asset(
            'assets/images/logo_vuathau.png',
            height: AppFont.lg,
            semanticLabel: 'Vua Thầu',
          ),
        AppText(
          title,
          size: showLogo ? AppTextSize.title : AppTextSize.large,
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
  }
}
