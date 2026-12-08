import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_camera_controls.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Khung xem ảnh toàn màn hình nền đen: nút Đóng tròn bên trái, tiêu đề (và [subtitle]) căn giữa, [action] bên phải.
class AppViewerFrame extends StatelessWidget {
  const AppViewerFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;

  /// Nút tròn bên phải, ví dụ "Tải ảnh về"; null thì để trống cho tiêu đề cân giữa.
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final sub = subtitle;
    return Scaffold(
      backgroundColor: c.media,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Row(
                spacing: AppSpace.s2,
                children: [
                  AppCameraRoundButton(
                    icon: AppIcons.close,
                    label: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppText(
                          title,
                          tone: AppTone.onBrand,
                          bold: true,
                          maxLines: 1,
                          align: TextAlign.center,
                        ),
                        if (sub != null && sub.isNotEmpty)
                          AppText(
                            sub,
                            size: AppTextSize.small,
                            tone: AppTone.onBrand,
                            strong: true,
                            maxLines: 1,
                            align: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                  action ?? const SizedBox.square(dimension: AppSize.control),
                ],
              ),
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
