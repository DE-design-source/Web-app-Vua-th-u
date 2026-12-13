import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

class AppTab {
  const AppTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.page = const SizedBox.shrink(),
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget page;
  final int badge;

  AppTab withPage(Widget page, {int badge = 0}) => AppTab(
    label: label,
    icon: icon,
    activeIcon: activeIcon,
    page: page,
    badge: badge,
  );
}

/// Nút tròn vàng giữa thanh tab: việc chính, hoặc nút chụp khi đang ở màn chụp ([selected]).
class AppShellCenter {
  const AppShellCenter({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool selected;
}

/// Màn mở từ nút giữa trả về khi người dùng bấm một tab: khung chuyển sang tab [index].
class AppShellExit {
  const AppShellExit(this.index);

  final int index;
}

/// Dựng thanh tab cho màn mở từ nút giữa (màn chụp): [onTab] rời màn rồi mở tab.
typedef AppShellBarBuilder = Widget Function(
  AppShellCenter center,
  ValueChanged<int> onTab,
);

/// Thanh dưới: 2 hoặc 4 tab chia đều hai bên nút tròn vàng ở giữa; [index] null là đang ở nút giữa.
class AppShellBar extends StatelessWidget {
  const AppShellBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    required this.center,
  }) : assert(
         tabs.length == 2 || tabs.length == 4,
         'Thanh dưới có 2 hoặc 4 tab',
       );

  final List<AppTab> tabs;
  final int? index;
  final ValueChanged<int> onChanged;
  final AppShellCenter center;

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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppSize.header + AppSpace.s4,
          child: Row(
            children: [
              for (var i = 0; i < half; i++) _tab(i),
              Expanded(child: _CenterItem(center: center)),
              for (var i = half; i < tabs.length; i++) _tab(i),
            ],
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
  const _CenterItem({required this.center});

  final AppShellCenter center;

  static const double _size = AppSize.control + AppSpace.s5;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final onTap = center.onTap;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: center.selected,
      label: center.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: -AppSpace.s6 - AppSpace.s1,
              child: AnimatedOpacity(
                opacity: onTap == null ? 0.5 : 1,
                duration: AppMotion.fast,
                child: Container(
                  width: _size,
                  height: _size,
                  decoration: BoxDecoration(
                    color: c.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.surface, width: AppSpace.s1),
                    boxShadow: [
                      AppShadow.lg,
                      if (center.selected)
                        BoxShadow(
                          color: c.accent.withValues(alpha: 0.4),
                          blurRadius: AppSpace.s4,
                          offset: const Offset(0, AppSpace.s1),
                        ),
                    ],
                  ),
                  child: Icon(
                    center.icon,
                    color: c.onAccent,
                    size: AppSize.icon + AppSpace.s2,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: AppSpace.s3,
              child: AppText(
                center.label,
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
