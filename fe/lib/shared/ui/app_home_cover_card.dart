import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ có ảnh bìa lớn bo góc, nhãn ở các góc trên ảnh, thông tin bên dưới.
class AppCoverCard extends StatelessWidget {
  const AppCoverCard({
    super.key,
    required this.cover,
    required this.child,
    required this.onTap,
    this.topLeft,
    this.topRight,
    this.bottomRight,
    this.aspectRatio = 16 / 10,
    this.framed = false,
  });

  final Widget cover;
  final Widget child;
  final VoidCallback onTap;
  final Widget? topLeft;
  final Widget? topRight;
  final Widget? bottomRight;
  final double aspectRatio;

  /// Thẻ nền trắng có bóng, ảnh sát mép trên, chữ thụt vào trong thẻ.
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(framed ? AppRadius.lg : AppRadius.xl);
    final inset = framed ? AppSpace.s2 : AppSpace.s3;
    final left = topLeft;
    final right = topRight;
    final corner = bottomRight;
    final card = Material(
      color: framed ? c.surface : Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: aspectRatio,
              child: ClipRRect(
                borderRadius: framed ? BorderRadius.zero : radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    cover,
                    if (left != null)
                      Positioned(left: inset, top: inset, child: left),
                    if (right != null)
                      Positioned(right: inset, top: inset, child: right),
                    if (corner != null)
                      Positioned(right: inset, bottom: inset, child: corner),
                  ],
                ),
              ),
            ),
            Padding(
              padding: framed
                  ? const EdgeInsets.all(AppSpace.s2)
                  : const EdgeInsets.only(top: AppSpace.s3),
              child: child,
            ),
          ],
        ),
      ),
    );
    if (!framed) return card;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [AppShadow.sm],
      ),
      child: card,
    );
  }
}
