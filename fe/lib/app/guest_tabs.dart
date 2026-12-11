import 'dart:async';

import 'package:buildmap/app/app_deps.dart';
import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/core/navigation/app_routes.dart';
import 'package:buildmap/features/auth/widgets/sign_in_required_sheet.dart';
import 'package:buildmap/features/site/pages/public_site_list_page.dart';
import 'package:buildmap/features/site/public_site_list_controller.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Tab Bản đồ của khách (ở vị trí thứ 4, sau nút Chụp ảnh).
const int guestMapTab = 3;

/// Tab Dự án, Khám phá của khách: cần tài khoản, bấm vào thì mời đăng nhập, không chuyển tab.
const Set<int> guestLockedTabs = {1, 2};

/// 4 tab của khách giống app cũ: Trang chủ (công trình CTV đã chụp) và Bản đồ xem tự do;
/// Dự án, Khám phá cần đăng nhập (xem [guestLockedTabs], không bao giờ hiện trang).
List<AppTab> guestTabs({
  required AppDeps deps,
  required VoidCallback onLogin,
  required Widget map,
}) => [
  mainNavTabs[0].withPage(GuestHomeTab(deps: deps, onLogin: onLogin)),
  mainNavTabs[1].withPage(const SizedBox.shrink()),
  mainNavTabs[2].withPage(const SizedBox.shrink()),
  mainNavTabs[3].withPage(map),
];

/// Khách bấm tab cần tài khoản: hộp "Bạn phải đăng nhập"; chọn Đăng nhập / Tạo tài khoản thì gọi [onLogin].
Future<void> showGuestLocked(BuildContext context, VoidCallback onLogin) async {
  final go = await showAppDialog<bool>(
    context,
    builder: (_) => const SignInRequiredSheet(),
  );
  if (go == true && context.mounted) onLogin();
}

/// Trang chủ của khách; giữ controller qua các lần khung dựng lại.
class GuestHomeTab extends StatefulWidget {
  const GuestHomeTab({super.key, required this.deps, required this.onLogin});

  final AppDeps deps;
  final VoidCallback onLogin;

  @override
  State<GuestHomeTab> createState() => _GuestHomeTabState();
}

class _GuestHomeTabState extends State<GuestHomeTab> {
  late final PublicSiteListController _controller = PublicSiteListController(
    widget.deps.sites,
  );

  @override
  Widget build(BuildContext context) => PublicSiteListPage(
    controller: _controller,
    onLogin: widget.onLogin,
    onOpen: (id) =>
        unawaited(Navigator.pushNamed(context, AppRoutes.publicSite(id))),
  );
}
