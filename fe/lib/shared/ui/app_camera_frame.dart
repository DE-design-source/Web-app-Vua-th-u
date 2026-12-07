import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Khung màn máy ảnh toàn màn hình nền đen, không AppBar; nội dung nằm trong SafeArea.
class AppCameraFrame extends StatelessWidget {
  const AppCameraFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.of(context).media,
    resizeToAvoidBottomInset: false,
    body: SafeArea(child: child),
  );
}
