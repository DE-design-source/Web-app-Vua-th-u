import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung xem ảnh toàn màn hình nền đen: tiêu đề và nút đóng ở trên.
class AppViewerFrame extends StatelessWidget {
  const AppViewerFrame({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.media,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const SizedBox(width: AppSpace.s4),
                Expanded(
                  child: AppText(title, tone: AppTone.onBrand, strong: true),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Đóng',
                  color: c.onBrand,
                  icon: const Icon(AppIcons.close),
                ),
              ],
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Mở màn xem toàn màn hình (ảnh, video) đè lên trang hiện tại.
Future<void> showAppViewer(BuildContext context, WidgetBuilder builder) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: builder));
