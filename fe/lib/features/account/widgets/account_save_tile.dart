import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Công tắc "Lưu ảnh vào máy": ảnh chụp lưu ngay vào thư viện ảnh của máy.
class AccountSaveTile extends StatelessWidget {
  const AccountSaveTile({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return MergeSemantics(
      child: AppListTile(
        large: true,
        leading: Icons.file_download_outlined,
        leadingTone: AppTone.info,
        title: 'Lưu ảnh vào máy',
        subtitle: kIsWeb
            ? 'Ảnh vừa chụp tải về máy, thư mục Download'
            : 'Ảnh vừa chụp vào thư viện ảnh, album Vua Thầu',
        onTap: () => onChanged(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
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
