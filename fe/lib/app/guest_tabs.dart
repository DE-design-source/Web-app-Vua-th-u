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
  AppTab(
    label: 'Trang chủ',
    icon: AppIcons.dossier,
    activeIcon: AppIcons.dossierActive,
    page: GuestPrompt(
      onLogin: onLogin,
      title: 'Trang chủ',
      heading: 'Đăng nhập để xem nhật ký công trình của bạn',
      icon: AppIcons.dossier,
    ),
  ),
  AppTab(
    label: 'Dự án',
    icon: AppIcons.stage,
    activeIcon: AppIcons.stage,
    page: GuestPrompt(
      onLogin: onLogin,
      title: 'Dự án',
      heading: 'Đăng nhập để lưu và quản lý dự án',
      icon: AppIcons.stage,
    ),
  ),
  AppTab(
    label: 'Khám phá',
    icon: AppIcons.explore,
    activeIcon: AppIcons.exploreActive,
    page: explore,
  ),
  AppTab(
    label: 'Bản đồ',
    icon: AppIcons.map,
    activeIcon: AppIcons.mapActive,
    page: map,
  ),
];
