import 'package:buildmap/app/shell_tabs.dart';
import 'package:buildmap/features/auth/widgets/guest_prompt.dart';
import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Tab Bản đồ của khách (ở vị trí thứ 4, sau nút Chụp ảnh).
const int guestMapTab = 3;

/// Tab Khám phá của khách: tin công khai của các nhà thầu, không cần đăng nhập.
const int guestExploreTab = 2;

/// 4 tab của khách theo thiết kế "App Chưa đăng nhập", giống khung nhà thầu:
/// Trang chủ, Dự án mời đăng nhập; Khám phá và Bản đồ xem công khai.
List<AppTab> guestTabs({
  required VoidCallback onLogin,
  required Widget explore,
  required Widget map,
}) => [
  mainNavTabs[0].withPage(
    GuestPrompt(
      onLogin: onLogin,
      title: 'Trang chủ',
      heading: 'Đăng nhập để xem nhật ký công trình của bạn',
      icon: AppIcons.dossier,
    ),
  ),
  mainNavTabs[1].withPage(
    GuestPrompt(
      onLogin: onLogin,
      title: 'Dự án',
      heading: 'Đăng nhập để lưu và quản lý dự án',
      icon: AppIcons.stage,
    ),
  ),
  mainNavTabs[2].withPage(explore),
  mainNavTabs[3].withPage(map),
];
