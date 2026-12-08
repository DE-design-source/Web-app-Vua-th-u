import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tab cần tài khoản khi chưa đăng nhập: mời đăng nhập, vẫn chụp hình được ngay.
class GuestPrompt extends StatelessWidget {
  const GuestPrompt({
    super.key,
    required this.onLogin,
    this.title = 'Hồ sơ',
    this.heading = 'Đăng nhập để xem hồ sơ và thu nhập',
    this.icon = AppIcons.account,
  });

  final VoidCallback onLogin;

  /// Tên tab, ở đầu trang.
  final String title;

  /// Câu mời ở giữa trang.
  final String heading;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppPage(
    title: title,
    subtitle: 'Chưa đăng nhập',
    showLogo: true,
    body: AppEmptyState(
      title: heading,
      message: 'Bạn vẫn có thể chụp hình ngay, đăng nhập khi gửi.',
      icon: icon,
      actionLabel: 'Đăng nhập',
      onAction: onLogin,
    ),
  );
}
