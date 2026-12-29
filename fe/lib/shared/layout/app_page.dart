import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

part 'app_page_parts.dart';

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
    this.sheet = false,
    this.titleLeading,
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

  /// Dạng bảng trượt: tấm trắng bo góc trên nền xanh, tiêu đề lớn và nút đóng tròn.
  final bool sheet;

  /// Ô nhỏ bên trái tiêu đề, vd ảnh đại diện "VT" của trang chat hỗ trợ.
  final Widget? titleLeading;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final back =
        !showLogo && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false);
    return ActionIconTheme(
      data: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(AppIcons.previous),
      ),
      child: sheet ? _sheet(c) : _scaffold(c, back),
    );
  }

  Widget _sheet(AppColors c) => Scaffold(
    backgroundColor: c.brandStrong,
    body: Stack(
      children: [
        Positioned.fill(child: _Gradient(colors: c)),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              child: ColoredBox(
                color: c.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SheetHeader(title: title, colors: c),
                    Expanded(child: body),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: _bottomBar(c),
  );

  /// Thanh nút dưới nổi lên trên bàn phím: Scaffold không tự đẩy
  /// bottomNavigationBar, bàn phím che mất nút (lỗi nhật ký nhà thầu 29/12/2026).
  Widget? _bottomBar(AppColors c) => bottom == null
      ? null
      : Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: DecoratedBox(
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
          ),
        );

  Widget _scaffold(AppColors c, bool back) {
    return Scaffold(
      appBar: _GradientBar(
        colors: c,
        bar: AppBar(
          centerTitle: false,
          toolbarHeight: AppSize.header + AppSpace.s3,
          automaticallyImplyLeading: !showLogo,
          titleSpacing: back ? 0 : AppSpace.s4,
          backgroundColor: Colors.transparent,
          title: _Title(
            title: title,
            subtitle: subtitle,
            showLogo: showLogo,
            leading: titleLeading,
          ),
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
      bottomNavigationBar: _bottomBar(c),
    );
  }
}
