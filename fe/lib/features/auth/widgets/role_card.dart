import 'package:buildmap/features/auth/auth_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Chọn vai trò khi tạo tài khoản: Cá nhân, Doanh nghiệp (nhà thầu), Cộng tác viên, Thẩm định viên.
class RolePicker extends StatelessWidget {
  const RolePicker({super.key, required this.selected, required this.onPick});

  final SignupRole? selected;
  final ValueChanged<SignupRole>? onPick;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: [
      RoleCard(
        icon: AppIcons.account,
        title: 'Cá nhân',
        subtitle: 'Kỹ sư, giám sát thi công, theo dõi tiến độ',
        selected: selected == SignupRole.personal,
        onTap: _tap(SignupRole.personal),
      ),
      RoleCard(
        icon: AppIcons.company,
        title: 'Doanh nghiệp',
        subtitle: 'Nhà thầu xây dựng, xưởng, nhà cung cấp',
        selected: selected == SignupRole.business,
        onTap: _tap(SignupRole.business),
      ),
      RoleCard(
        icon: AppIcons.partner,
        title: 'Cộng tác viên',
        subtitle: 'Tham gia hợp tác cùng Vua Thầu',
        selected: selected == SignupRole.ctv,
        onTap: _tap(SignupRole.ctv),
        warm: true,
      ),
      RoleCard(
        icon: AppIcons.star,
        title: 'Thẩm định viên',
        subtitle: 'Chấm điểm thẩm định công trình cho Vua Thầu',
        selected: selected == SignupRole.appraiser,
        onTap: _tap(SignupRole.appraiser),
      ),
    ],
  );

  VoidCallback? _tap(SignupRole role) {
    final pick = onPick;
    return pick == null ? null : () => pick(role);
  }
}

/// Một ô vai trò: icon, tên, mô tả, nút tròn bên phải.
class RoleCard extends StatelessWidget {
  const RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.warm = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;
  final bool warm;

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
        child: Row(
          spacing: AppSpace.s3,
          children: [
            AppIconBox(icon, highlighted: selected, warm: warm && !selected),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s1,
                children: [
                  AppText(title, size: AppTextSize.large, strong: true),
                  AppText(
                    subtitle,
                    size: AppTextSize.small,
                    tone: AppTone.muted,
                  ),
                ],
              ),
            ),
            Icon(
              selected ? AppIcons.current : AppIcons.pending,
              color: selected ? c.primary : c.textSubtle,
              size: AppSize.icon,
            ),
          ],
        ),
      ),
    );
  }
}
