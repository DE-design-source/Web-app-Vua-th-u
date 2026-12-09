import 'package:buildmap/shared/layout/app_shell.dart';
import 'package:buildmap/shared/ui/app_icons.dart';

/// Tab của cộng tác viên: Hồ sơ, Bản đồ (nút Chụp hình ở giữa).
const List<AppTab> ctvNavTabs = [
  AppTab(
    label: 'Hồ sơ',
    icon: AppIcons.dossier,
    activeIcon: AppIcons.dossierActive,
  ),
  AppTab(label: 'Bản đồ', icon: AppIcons.map, activeIcon: AppIcons.mapActive),
];

/// Tab của nhà thầu và của khách: Trang chủ, Dự án, Khám phá, Bản đồ (nút Chụp ảnh ở giữa).
const List<AppTab> mainNavTabs = [
  AppTab(
    label: 'Trang chủ',
    icon: AppIcons.dossier,
    activeIcon: AppIcons.dossierActive,
  ),
  AppTab(label: 'Dự án', icon: AppIcons.stage, activeIcon: AppIcons.stage),
  AppTab(
    label: 'Khám phá',
    icon: AppIcons.explore,
    activeIcon: AppIcons.exploreActive,
  ),
  AppTab(label: 'Bản đồ', icon: AppIcons.map, activeIcon: AppIcons.mapActive),
];

/// Thanh tab dưới màn chụp (thiết kế "App Chưa đăng nhập", "App - Chụp ảnh công trình"):
/// nút giữa là nút chụp, bấm tab thì rời màn chụp về tab đó.
AppShellBarBuilder shellNavBar(List<AppTab> tabs) =>
    (center, onTab) =>
        AppShellBar(tabs: tabs, index: null, onChanged: onTab, center: center);
