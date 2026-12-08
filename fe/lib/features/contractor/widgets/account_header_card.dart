import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/widgets/account_initials.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ đầu trang Cài đặt: chữ viết tắt + tên công ty, "Nhà thầu · Xem hồ sơ cá nhân"; bấm mở hồ sơ công ty.
class AccountHeaderCard extends StatelessWidget {
  const AccountHeaderCard({super.key, required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: AppCard(
      onTap: onTap,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          AccountInitials(name.isEmpty ? 'N' : coInitials(name), large: true),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(name, strong: true, maxLines: 2),
                const AppText(
                  'Nhà thầu · Xem hồ sơ cá nhân',
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                ),
              ],
            ),
          ),
          Icon(AppIcons.next, color: AppColors.of(context).textSubtle),
        ],
      ),
    ),
  );
}
