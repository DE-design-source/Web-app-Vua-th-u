import 'package:buildmap/core/utils/company_name.dart';
import 'package:buildmap/features/contractor/contractor_extra_model.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/shared/ui/app_dialog.dart';
import 'package:buildmap/shared/ui/app_list.dart';
import 'package:buildmap/shared/ui/app_section.dart';
import 'package:material_ui/material_ui.dart';

enum ExploreContact { call, zalo }

/// Nút "Liên hệ" của tin Khám phá: gọi điện hoặc nhắn Zalo.
Future<ExploreContact?> showExploreContact(
  BuildContext context,
  NtExploreItem item,
) => showAppBottomSheet<ExploreContact>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppSectionHeader('Liên hệ ${displayCompanyName(item.company)}'),
      AppListTile(
        leading: AccountIcons.call,
        title: 'Gọi điện',
        subtitle: item.phone,
        onTap: () => Navigator.pop(sheet, ExploreContact.call),
      ),
      AppListTile(
        leading: AccountIcons.chat,
        title: 'Nhắn Zalo',
        onTap: () => Navigator.pop(sheet, ExploreContact.zalo),
      ),
    ],
  ),
);
