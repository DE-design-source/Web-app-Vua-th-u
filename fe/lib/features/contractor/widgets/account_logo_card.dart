import 'dart:typed_data';

import 'package:buildmap/core/theme/app_tokens.dart';
import 'package:buildmap/features/contractor/contractor_logo_controller.dart';
import 'package:buildmap/features/contractor/widgets/account_logo_preview.dart';
import 'package:buildmap/shared/ui/app_button.dart';
import 'package:buildmap/shared/ui/app_card.dart';
import 'package:buildmap/shared/ui/app_fields.dart';
import 'package:buildmap/shared/ui/app_icons.dart';
import 'package:buildmap/shared/ui/app_text.dart';
import 'package:material_ui/material_ui.dart';

/// Logo đang dùng, nút tải / đổi / bỏ logo, HOẶC tên thương hiệu dạng chữ.
class AccountLogoCard extends StatelessWidget {
  const AccountLogoCard({
    super.key,
    required this.brand,
    required this.shownBrand,
    required this.company,
    required this.logo,
    required this.hasLogo,
    required this.isUploading,
    required this.onPick,
    required this.onRemove,
  });

  final TextEditingController brand;
  final String shownBrand;
  final String company;
  final Uint8List? logo;
  final bool hasLogo;
  final bool isUploading;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s3,
        children: [
          Row(
            spacing: AppSpace.s3,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: ColoredBox(
                  color: c.brand,
                  child: SizedBox(
                    width: AppSize.thumb,
                    height: AppSize.control,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s1),
                      child: Center(
                        child: AccountBrandMark(brand: shownBrand, logo: logo),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppText('Logo đang dùng', strong: true),
                    AppText(
                      hasLogo
                          ? 'Logo công ty đã tải lên'
                          : 'Mặc định: tên công ty dạng chữ',
                      size: AppTextSize.small,
                      tone: AppTone.muted,
                    ),
                  ],
                ),
              ),
              if (hasLogo)
                AppButton(
                  label: 'Bỏ logo',
                  variant: AppButtonVariant.danger,
                  expand: false,
                  onPressed: isUploading ? null : onRemove,
                ),
            ],
          ),
          AppButton(
            label: hasLogo ? 'Đổi logo công ty' : 'Tải logo công ty lên',
            icon: AppIcons.upload,
            variant: AppButtonVariant.accent,
            loading: isUploading,
            onPressed: isUploading ? null : onPick,
          ),
          const AppText(
            'PNG nền trong, tối thiểu 300×300px',
            size: AppTextSize.caption,
            tone: AppTone.muted,
            align: TextAlign.center,
          ),
          Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(child: Divider(color: c.border)),
              const AppText(
                'HOẶC',
                size: AppTextSize.caption,
                tone: AppTone.muted,
                strong: true,
              ),
              Expanded(child: Divider(color: c.border)),
            ],
          ),
          AppTextField(
            label: 'Nhập tên thương hiệu tại đây',
            controller: brand,
            maxLength: ntBrandMaxLength,
            placeholder: company.isNotEmpty ? company : 'Smartcons',
            hint: hasLogo
                ? 'Đang dùng logo: tên này dùng khi bỏ logo'
                : 'Hiện dạng chữ trên ảnh khi chưa có logo',
          ),
        ],
      ),
    );
  }
}
