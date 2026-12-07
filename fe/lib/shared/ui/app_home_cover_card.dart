import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ có ảnh bìa lớn bo góc, nhãn ở hai góc trên ảnh, thông tin bên dưới.
class AppCoverCard extends StatelessWidget {
  const AppCoverCard({
    super.key,
    required this.cover,
    required this.child,
    required this.onTap,
    this.topLeft,
    this.topRight,
  });

  final Widget cover;
  final Widget child;
  final VoidCallback onTap;
  final Widget? topLeft;
  final Widget? topRight;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    final left = topLeft;
    final right = topRight;
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    cover,
                    if (left != null)
                      Positioned(
                        left: AppSpace.s3,
                        top: AppSpace.s3,
                        child: left,
                      ),
                    if (right != null)
                      Positioned(
                        right: AppSpace.s3,
                        top: AppSpace.s3,
                        child: right,
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s3),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
