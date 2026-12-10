import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Dòng cài đặt bật / tắt: icon, tiêu đề, chú thích, công tắc bên phải.
class AccountSwitchTile extends StatelessWidget {
  const AccountSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final IconData? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final change = onChanged;
    return MergeSemantics(
      child: AppListTile(
        title: title,
        subtitle: subtitle,
        leading: leading,
        leadingTone: AppTone.info,
        onTap: change == null ? null : () => change(!value),
        trailing: Switch(
          value: value,
          onChanged: change,
          activeTrackColor: c.success,
          activeThumbColor: c.onPrimary,
          inactiveTrackColor: c.borderStrong,
          inactiveThumbColor: c.surface,
          trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        ),
      ),
    );
  }
}
