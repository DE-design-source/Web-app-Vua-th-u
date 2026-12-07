import 'package:buildmap/shared/layout/app_page.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tab Hồ sơ khi chưa đăng nhập: mời đăng nhập để xem hồ sơ và thu nhập.
class GuestPrompt extends StatelessWidget {
  const GuestPrompt({super.key, required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Hồ sơ',
    subtitle: 'Chưa đăng nhập',
    showLogo: true,
    body: AppEmptyState(
      title: 'Đăng nhập để xem hồ sơ và thu nhập',
      message: 'Bạn vẫn có thể chụp hình ngay, đăng nhập khi gửi.',
      icon: AppIcons.account,
      actionLabel: 'Đăng nhập',
      onAction: onLogin,
    ),
  );
}
