import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:material_ui/material_ui.dart';

/// Lớp chữ góc dưới trái khung ngắm: các dòng thời gian, vị trí; có [brand] thì tên công ty, vạch trắng rồi mới tới các dòng;
/// có [corner] thì vạch trắng, các dòng và [corner] ở góc dưới phải; không có cả hai thì vạch dọc vàng.
class AppCameraStamp extends StatelessWidget {
  const AppCameraStamp({
    super.key,
    required this.lines,
    this.brand,
    this.corner,
  });

  final List<String> lines;

  /// Logo hoặc tên công ty bên trái, ngăn với các dòng bằng vạch dọc trắng.
  final Widget? brand;

  /// Dấu nhỏ ở góc dưới phải (logo Vua Thầu), ngang đáy dòng cuối.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final b = brand;
    final k = corner;
    if (k != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpace.s3,
        children: [
          Expanded(child: _ruled(context, b)),
          k,
        ],
      );
    }
    if (b == null) return _accented(context);
    return _ruled(context, b);
  }

  /// [brand] (nếu có), vạch dọc trắng, các dòng.
  Widget _ruled(BuildContext context, Widget? brand) {
    final c = AppColors.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          if (brand != null) Center(child: brand),
          Container(width: 1, color: c.onBrand.withValues(alpha: 0.6)),
          Expanded(child: _lines(context)),
        ],
      ),
    );
  }

  Widget _lines(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.s1 / 2,
    children: [
      for (final line in lines)
        Text(
          line,
          style: appOnMediaStyle(
            context,
            size: AppFont.xs,
            weight: AppFont.medium,
            // Khít chữ một chút để địa chỉ thường gặp nằm gọn một dòng.
          ).copyWith(letterSpacing: -0.3),
        ),
    ],
  );

  Widget _accented(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        left: BorderSide(
          color: AppColors.of(context).accent,
          width: AppSpace.s1 - 1,
        ),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.only(left: AppSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s2,
        children: [
          for (final line in lines)
            Text(line, style: appOnMediaStyle(context, size: AppFont.lg)),
        ],
      ),
    ),
  );
}

/// Tên công ty đậm, nhỏ, đặt bên trái dòng in của nhà thầu.
class AppCameraBrandName extends StatelessWidget {
  const AppCameraBrandName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: AppSize.thumb + AppSize.iconLg),
    child: Text(
      name,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      // Tên xuống dòng thì ôm sát chữ, nhường chỗ cho địa chỉ.
      textWidthBasis: TextWidthBasis.longestLine,
      style: appOnMediaStyle(context, size: AppFont.xs, weight: AppFont.bold),
    ),
  );
}
