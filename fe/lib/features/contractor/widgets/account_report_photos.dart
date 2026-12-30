import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_photo.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Báo cáo cho khách hàng (mẫu 30/12/2026): địa chỉ công trình và mọi ảnh của nhật ký, lưới 3 cột.
class AccountReportPhotos extends StatelessWidget {
  const AccountReportPhotos({
    super.key,
    required this.address,
    required this.photoUrls,
  });

  final String address;

  /// Link đầy đủ của ảnh nhỏ.
  final List<String> photoUrls;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s3,
      children: [
        if (address.isNotEmpty)
          Row(
            spacing: AppSpace.s2,
            children: [
              Icon(
                AppIcons.place,
                size: AppSize.icon,
                color: AppColors.of(context).text,
              ),
              Expanded(child: AppText(address, strong: true, maxLines: 2)),
            ],
          ),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: AppSpace.s2,
          crossAxisSpacing: AppSpace.s2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final u in photoUrls)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: AppPhoto(source: AppPhotoSource(u, const {})),
              ),
          ],
        ),
      ],
    ),
  );
}
