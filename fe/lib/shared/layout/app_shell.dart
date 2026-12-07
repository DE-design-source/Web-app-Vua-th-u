import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AppTab {
  const AppTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.page,
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget page;
  final int badge;
}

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

  Widget _tab(int i) => Expanded(
    child: _TabItem(
      tab: tabs[i],
      selected: index == i,
      onTap: () => onChanged(i),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final half = tabs.length ~/ 2;
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [for (final tab in tabs) tab.page],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.border)),
        ),
        child: SafeArea(
          child: SizedBox(
            height: AppSize.header + AppSpace.s2,
            child: Row(
              children: [
                for (var i = 0; i < half; i++) _tab(i),
                Expanded(
                  child: _CenterItem(
                    label: centerLabel,
                    icon: centerIcon,
                    onTap: onCenter,
                  ),
                ),
                for (var i = half; i < tabs.length; i++) _tab(i),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final color = selected ? c.brand : c.textSubtle;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.s1,
          children: [
            Container(
              width: AppSize.icon + AppSpace.s4,
              height: AppSpace.s1 / 2,
              color: selected ? c.accent : Colors.transparent,
            ),
            Badge(
              isLabelVisible: tab.badge > 0,
              backgroundColor: c.danger,
              label: Text('${tab.badge}'),
              child: Icon(selected ? tab.activeIcon : tab.icon, color: color),
            ),
            AppText(
              tab.label,
              size: AppTextSize.small,
              tone: selected ? AppTone.normal : AppTone.subtle,
              strong: selected,
              maxLines: 1,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterItem extends StatelessWidget {
  const _CenterItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  static const double _size = AppSize.control + AppSpace.s5;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: -AppSpace.s6,
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  color: c.accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: AppSpace.s1),
                  boxShadow: const [AppShadow.lg],
                ),
                child: Icon(
                  icon,
                  color: c.onAccent,
                  size: AppSize.icon + AppSpace.s2,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppText(
                label,
                size: AppTextSize.small,
                strong: true,
                maxLines: 1,
                align: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
