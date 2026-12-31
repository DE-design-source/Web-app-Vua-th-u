import 'package:buildmap/core/session/user_model.dart';
import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Màn đăng nhập: chọn Cộng tác viên, Nhà thầu hay Thẩm định viên (như các ô trên web).
/// Chưa chọn thì coi như Cộng tác viên; đăng nhập ô nào vào đúng vai trò ô đó, nhầm ô thì chỉ báo.
class LoginRoleTiles extends StatelessWidget {
  const LoginRoleTiles({super.key, required this.selected, this.onPick});

  final UserRole selected;
  final ValueChanged<UserRole>? onPick;

  static const _roles = [
    (UserRole.ctv, AppIcons.partner, 'Cộng tác viên'),
    (UserRole.nhathau, AppIcons.company, 'Nhà thầu'),
    (UserRole.appraiser, AppIcons.star, 'Thẩm định viên'),
  ];

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    // các ô cao bằng nhau khi tên xuống 2 dòng; trang đăng nhập cuộn được nên chiều cao không giới hạn
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        for (final (role, icon, title) in _roles)
          Expanded(
            child: _Tile(
              icon: icon,
              title: title,
              selected: role == selected,
              onTap: onPick == null ? null : () => onPick?.call(role),
            ),
          ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Đăng nhập với vai trò $title',
    excludeSemantics: true,
    child: AppCard(
      selected: selected,
      onTap: onTap,
      child: Column(
        spacing: AppSpace.s2,
        children: [
          AppIconBox(icon, highlighted: selected),
          AppText(
            title,
            size: AppTextSize.small,
            strong: true,
            align: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
