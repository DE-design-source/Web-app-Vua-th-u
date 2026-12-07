import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Nút nhỏ nền tối đặt ở góc ảnh, video; vùng chạm 48.
class AppCornerAction extends StatelessWidget {
  const AppCornerAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox.square(
          dimension: AppSpace.s8,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.overlay,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
        ),
        IconTheme(
          data: IconThemeData(color: c.onBrand, size: AppSize.icon),
          child: child,
        ),
      ],
    );
  }
}

/// Ô video vuông nền xanh đậm: nút phát tròn trắng ở giữa, chữ ở góc dưới.
class AppVideoTile extends StatelessWidget {
  const AppVideoTile({
    super.key,
    required this.label,
    required this.playLabel,
    required this.onPlay,
    this.action,
  });

  final String label;

  /// Nói rõ video nào, ví dụ "Phát video 1".
  final String playLabel;
  final VoidCallback onPlay;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final a = action;
    return AspectRatio(
      aspectRatio: 1,
      child: Material(
        color: c.brand,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.brandStrong, c.brand, c.brandSoft],
                ),
              ),
              child: Semantics(
                button: true,
                label: playLabel,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onPlay,
                  child: Center(
                    child: Container(
                      width: AppSize.iconLg,
                      height: AppSize.iconLg,
                      decoration: BoxDecoration(
                        color: c.onBrand,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(AppIcons.playFill, color: c.brandStrong),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppSpace.s2,
              bottom: AppSpace.s2,
              right: AppSpace.s2,
              child: AppText(
                label,
                size: AppTextSize.caption,
                tone: AppTone.onBrand,
                strong: true,
                maxLines: 1,
              ),
            ),
            if (a != null)
              Positioned(top: 0, right: 0, child: AppCornerAction(child: a)),
          ],
        ),
      ),
    );
  }
}
