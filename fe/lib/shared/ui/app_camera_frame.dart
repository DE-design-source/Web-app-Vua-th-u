import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Khung màn máy ảnh toàn màn hình nền xanh đậm, không AppBar; nội dung nằm trong SafeArea.
class AppCameraFrame extends StatelessWidget {
  const AppCameraFrame({super.key, required this.child, this.bottomBar});

  final Widget child;

  /// Thanh dưới nền sáng (thanh tab của khung chính), nằm ngoài vùng xanh.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.of(context).brandStrong,
    resizeToAvoidBottomInset: false,
    body: SafeArea(bottom: bottomBar == null, child: child),
    bottomNavigationBar: bottomBar,
  );
}

/// Vùng ảnh bo góc dưới: khung ngắm, dải xanh đậm bo góc dưới ở đầu (sau thanh nút), rồi các lớp phủ.
class AppCameraViewport extends StatelessWidget {
  const AppCameraViewport({
    super.key,
    required this.viewfinder,
    required this.overlays,
  });

  final Widget viewfinder;

  /// Thanh nút trên, dòng giờ / vị trí... vẽ đè lên khung ngắm.
  final List<Widget> overlays;

  @override
  Widget build(BuildContext context) {
    const bottom = BorderRadius.vertical(bottom: Radius.circular(AppRadius.xl));
    return ClipRRect(
      borderRadius: bottom,
      child: Stack(
        children: [
          Positioned.fill(child: viewfinder),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: AppSize.header + AppSpace.s2,
            child: ClipRRect(
              borderRadius: bottom,
              child: ColoredBox(color: AppColors.of(context).brandStrong),
            ),
          ),
          ...overlays,
        ],
      ),
    );
  }
}
