import 'dart:typed_data';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/widgets/account_icons.dart';
import 'package:buildmap/shared/ui/app_brand.dart';
import 'package:buildmap/shared/ui/app_feedback.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_pill.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Ảnh mẫu với dải chữ in như khi chụp nhật ký: logo hoặc tên thương hiệu, giờ, địa chỉ, nhãn xác minh.
class AccountLogoPreview extends StatelessWidget {
  const AccountLogoPreview({
    super.key,
    required this.brand,
    required this.logo,
    required this.size,
    required this.badge,
  });

  final String brand;
  final Uint8List? logo;

  /// 1 nhỏ, 2 vừa, 3 lớn.
  final int size;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final scale = switch (size) {
      1 => 0.8,
      3 => 1.25,
      _ => 1.0,
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: c.surfaceAlt,
              child: Icon(AppIcons.stage, size: AppSize.thumb, color: c.field),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ColoredBox(
                color: c.overlay,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s3),
                  child: Row(
                    spacing: AppSpace.s3,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints.tightFor(
                          height: AppSize.iconLg * scale,
                        ),
                        child: Image.asset(
                          appMapLogoAsset,
                          semanticLabel: 'Logo Vua Thầu Map',
                        ),
                      ),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              '05/12/2026 08:30',
                              size: AppTextSize.small,
                              tone: AppTone.onBrand,
                              strong: true,
                            ),
                            AppText(
                              '23 Trần Bạch Đằng, P. An Khánh, TP. HCM',
                              size: AppTextSize.caption,
                              tone: AppTone.onBrandMuted,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (badge)
              const Positioned(
                top: AppSpace.s3,
                right: AppSpace.s3,
                child: AppPill(
                  'Vua Thầu xác minh',
                  tone: AppStatusTone.ok,
                  onPhoto: true,
                  icon: AccountIcons.verified,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
