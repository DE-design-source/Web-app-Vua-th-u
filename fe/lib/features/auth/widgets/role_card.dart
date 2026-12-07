import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Hai ô "Bạn là": Cộng tác viên, Nhà thầu.
class RolePicker extends StatelessWidget {
  const RolePicker({super.key, required this.selected, required this.onPick});

  final UserRole? selected;
  final ValueChanged<UserRole>? onPick;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.s3,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: RoleCard(
          icon: AppIcons.camera,
          title: 'Cộng tác viên',
          subtitle: 'Chụp công trình, nhận tiền',
          selected: selected == UserRole.ctv,
          onTap: _tap(UserRole.ctv),
        ),
      ),
      Expanded(
        child: RoleCard(
          icon: AppIcons.stage,
          title: 'Nhà thầu',
          subtitle: 'Nhật ký thi công, hồ sơ năng lực',
          selected: selected == UserRole.nhathau,
          onTap: _tap(UserRole.nhathau),
        ),
      ),
    ],
  );

  VoidCallback? _tap(UserRole role) {
    final pick = onPick;
    return pick == null ? null : () => pick(role);
  }
}

class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: AppCard(
        selected: selected,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s1,
          children: [
            Row(
              children: [
                AppIconBox(icon, highlighted: selected),
                const Spacer(),
                Icon(
                  selected ? AppIcons.current : AppIcons.pending,
                  color: selected ? c.onAccent : c.textSubtle,
                  size: AppSize.icon,
                ),
              ],
            ),
            AppText(title, size: AppTextSize.large, strong: true),
            AppText(subtitle, size: AppTextSize.small, tone: AppTone.muted),
          ],
        ),
      ),
    );
  }
}
