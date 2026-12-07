import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Thẻ vàng "Chụp nhật ký hôm nay": vào camera ngay, chụp xong mới chọn dự án.
class HomeCaptureCard extends StatelessWidget {
  const HomeCaptureCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: AppCard(
      selected: true,
      onTap: onTap,
      child: Row(
        spacing: AppSpace.s3,
        children: [
          const AppIconBox(AppIcons.camera, highlighted: true),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  'Chụp nhật ký hôm nay',
                  size: AppTextSize.large,
                  bold: true,
                ),
                AppText(
                  'Tự động lưu ngày giờ & GPS',
                  size: AppTextSize.small,
                  tone: AppTone.muted,
                ),
              ],
            ),
          ),
          Icon(AppIcons.next, color: AppColors.of(context).text),
        ],
      ),
    ),
  );
}
