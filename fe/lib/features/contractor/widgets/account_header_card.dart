import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_format.dart';
import 'package:buildmap/features/contractor/widgets/account_initials.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ đầu trang Cài đặt: chữ viết tắt + tên công ty, "Nhà thầu · SĐT".
class AccountHeaderCard extends StatelessWidget {
  const AccountHeaderCard({super.key, required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      spacing: AppSpace.s3,
      children: [
        AccountInitials(name.isEmpty ? 'N' : coInitials(name), large: true),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(name, strong: true, maxLines: 2),
              AppText(
                phone.isEmpty ? 'Nhà thầu' : 'Nhà thầu · $phone',
                size: AppTextSize.small,
                tone: AppTone.muted,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
