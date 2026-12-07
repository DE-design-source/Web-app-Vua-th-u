import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Thanh tiến độ chia đoạn, ví dụ 2/5 hồ sơ.
class AppSegmentBar extends StatelessWidget {
  const AppSegmentBar({
    super.key,
    required this.total,
    required this.filled,
    this.colors,
  });

  final int total;
  final int filled;

  /// Màu riêng từng đoạn đã đầy; không có thì dùng màu chính.
  final List<Color>? colors;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: '$filled trên $total',
      excludeSemantics: true,
      child: Row(
        spacing: AppSpace.s1,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: AppSpace.s1,
                decoration: BoxDecoration(
                  color: i < filled
                      ? (colors != null && i < colors!.length
                            ? colors![i]
                            : c.primary)
                      : c.border,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
