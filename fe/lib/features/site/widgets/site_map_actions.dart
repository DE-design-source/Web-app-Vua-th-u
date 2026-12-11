import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Nút trên thanh tiêu đề bản đồ: Thu nhập, Tài khoản; chưa đăng nhập thì chỉ nút người mở Cài đặt hồ sơ.
class SiteMapActions extends StatelessWidget {
  const SiteMapActions({super.key, required this.guest});

  final bool guest;

  Future<void> _onRoute(BuildContext context, String route) async {
    await Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: guest
        ? [
            AppIconButton(
              icon: AppIcons.account,
              label: 'Tài khoản và cài đặt',
              onPressed: () => _onRoute(context, AppRoutes.guestSettings),
            ),
          ]
        : [
            AppIconButton(
              icon: AppIcons.income,
              label: 'Thu nhập',
              onPressed: () => _onRoute(context, AppRoutes.income),
            ),
            AppIconButton(
              icon: AppIcons.account,
              label: 'Tài khoản',
              onPressed: () => _onRoute(context, AppRoutes.account),
            ),
          ],
  );
}
