import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_overlay.dart';
import 'package:material_ui/material_ui.dart';

/// Lớp chữ đáy khung ngắm: vạch trắng, các dòng thời gian, vị trí bên trái, [corner] ở góc dưới phải;
/// không có [corner] thì chỉ các dòng với vạch dọc vàng.
class AppCameraStamp extends StatelessWidget {
  const AppCameraStamp({super.key, required this.lines, this.corner});

  final List<String> lines;

  /// Góc dưới phải, ngang đáy dòng cuối: logo Vua Thầu, hoặc logo / tên công ty của nhà thầu.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final k = corner;
    if (k == null) return _accented(context);
    final c = AppColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: AppSpace.s3,
      children: [
        Expanded(
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s2,
              children: [
                Container(width: 1, color: c.onBrand.withValues(alpha: 0.6)),
                Expanded(child: _lines(context)),
              ],
            ),
          ),
        ),
        k,
      ],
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

/// Tên công ty đậm, nhỏ, ở góc dưới phải khung ngắm của nhà thầu (khi chưa có logo).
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
      textAlign: TextAlign.end,
      // Tên xuống dòng thì ôm sát chữ, nhường chỗ cho địa chỉ.
      textWidthBasis: TextWidthBasis.longestLine,
      style: appOnMediaStyle(context, size: AppFont.xs, weight: AppFont.bold),
    ),
  );
}
