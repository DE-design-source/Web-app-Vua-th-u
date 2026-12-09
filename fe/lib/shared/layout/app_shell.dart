import 'package:buildmap/shared/layout/app_shell_bar.dart';
import 'package:material_ui/material_ui.dart';

export 'package:buildmap/shared/layout/app_shell_bar.dart';

/// Khung chính: 2 hoặc 4 tab chia đều hai bên, nút tròn vàng ở giữa cho việc chính.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    required this.centerLabel,
    required this.centerIcon,
    required this.onCenter,
  }) : assert(
         tabs.length == 2 || tabs.length == 4,
         'Thanh dưới có 2 hoặc 4 tab',
       );

  final List<AppTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final String centerLabel;
  final IconData centerIcon;
  final VoidCallback onCenter;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: index,
      children: [for (final tab in tabs) tab.page],
    ),
    bottomNavigationBar: AppShellBar(
      tabs: tabs,
      index: index,
      onChanged: onChanged,
      center: AppShellCenter(
        label: centerLabel,
        icon: centerIcon,
        onTap: onCenter,
      ),
    ),
  );
}
