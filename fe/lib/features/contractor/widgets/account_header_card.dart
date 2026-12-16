import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/core/utils/company_name.dart';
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
          _Monogram(name.isEmpty ? 'N' : companyInitials(name)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  name.isNotEmpty
                      ? displayCompanyName(name)
                      : 'Công ty của bạn',
                  size: AppTextSize.large,
                  bold: true,
                  maxLines: 2,
                ),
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

/// Ô vuông bo góc, viền và chữ viết tắt màu chữ chính.
class _Monogram extends StatelessWidget {
  const _Monogram(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: c.text, width: 2),
      ),
      child: SizedBox.square(
        dimension: AppSize.control,
        child: Center(
          child: AppText(
            text,
            size: AppTextSize.large,
            bold: true,
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}
